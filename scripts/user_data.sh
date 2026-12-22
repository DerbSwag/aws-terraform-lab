#!/bin/bash
set -euo pipefail
umask 077
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y ca-certificates curl openssl docker.io docker-compose-v2
systemctl enable --now docker

# Ubuntu AWS AMIs usually ship with SSM Agent; install it if absent.
if ! snap list amazon-ssm-agent >/dev/null 2>&1 && ! dpkg -s amazon-ssm-agent >/dev/null 2>&1; then
  apt-get install -y snapd
  snap install amazon-ssm-agent --classic
fi
if snap list amazon-ssm-agent >/dev/null 2>&1; then
  snap start --enable amazon-ssm-agent
else
  systemctl enable --now amazon-ssm-agent
fi

# IMDSv2 on the host provides a per-instance stream name. No static AWS keys.
token=$(curl --fail --silent --show-error --retry 5 --retry-delay 2 --connect-timeout 3 --max-time 10 -X PUT 'http://169.254.169.254/latest/api/token' -H 'X-aws-ec2-metadata-token-ttl-seconds: 60')
instance_id=$(curl --fail --silent --show-error --connect-timeout 3 --max-time 10 -H "X-aws-ec2-metadata-token: $token" 'http://169.254.169.254/latest/meta-data/instance-id')
install -d -m 700 /opt/app
cd /opt/app

# Generate the lab database password on the instance, never in Terraform state.
if [ ! -s .env ]; then
  printf 'DB_PASSWORD=%s\n' "$(openssl rand -hex 32)" > .env
fi
chmod 600 .env
# Persist the host-specific logging settings separately from the password.
cat > logging.env <<EOF
INSTANCE_ID=$instance_id
EOF
chmod 600 logging.env

cat > docker-compose.yml <<'EOF'
x-awslogs: &awslogs
  driver: awslogs
  options: &awslogs-options
    awslogs-region: "${aws_region}"
    awslogs-group: "${log_group}"
    awslogs-create-group: "false"

services:
  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: appdb
      POSTGRES_USER: app
      POSTGRES_PASSWORD: "$${DB_PASSWORD}"
    volumes:
      - db_data:/var/lib/postgresql/data
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "pg_isready", "-U", "app", "-d", "appdb"]
      interval: 10s
      timeout: 5s
      retries: 12
    logging:
      <<: *awslogs
      options:
        <<: *awslogs-options
        awslogs-stream: "$${INSTANCE_ID}/db"

  fastapi:
    image: "${app_image}"
    environment:
      DB_HOST: db
      DB_PORT: "5432"
      DB_NAME: appdb
      DB_USER: app
      DB_PASSWORD: "$${DB_PASSWORD}"
      DB_SSLMODE: disable
      APP_ENV: aws-lab
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/readyz', timeout=5).close()"]
      interval: 15s
      timeout: 6s
      retries: 12
    logging:
      <<: *awslogs
      options:
        <<: *awslogs-options
        awslogs-stream: "$${INSTANCE_ID}/fastapi"

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/conf.d/default.conf:ro
    depends_on:
      fastapi:
        condition: service_healthy
    restart: unless-stopped
    logging:
      <<: *awslogs
      options:
        <<: *awslogs-options
        awslogs-stream: "$${INSTANCE_ID}/nginx"

volumes:
  db_data:
EOF

cat > nginx.conf <<'EOF'
server {
    listen 80;
    location / {
        proxy_pass http://fastapi:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

# Wait for role propagation and image pulls; bounded retries on transient failures.
for attempt in 1 2 3; do
  if docker compose --env-file .env --env-file logging.env up -d --wait --wait-timeout 240; then
    exit 0
  fi
  sleep 15
done
echo "App bootstrap failed after three attempts; inspect cloud-init and Docker logs." >&2
exit 1
