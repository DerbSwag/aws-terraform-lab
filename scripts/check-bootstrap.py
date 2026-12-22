#!/usr/bin/env python3
"""Render EC2 user data and validate its embedded Compose config without starting Docker."""
import argparse
import base64
import json
from pathlib import Path
import re
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--terraform", default="terraform")
    parser.add_argument("--bash", default="bash")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    expression = (
        'base64encode(templatefile("scripts/user_data.sh", {'
        'aws_region="ap-southeast-1", log_group="/aws/ec2/devops-lab/containers",'
        'app_image="ghcr.io/derbswag/devops-fastapi-lab:latest"}))'
    )
    output = subprocess.run(
        [args.terraform, "console", "-no-color", "-var=allowed_http_cidr=203.0.113.10/32"],
        input=expression + "\n", text=True, capture_output=True, check=True, cwd=root,
    ).stdout
    rendered = base64.b64decode(json.loads(output.strip())).decode()
    with tempfile.TemporaryDirectory(dir=root / ".terraform", prefix="bootstrap-check-") as directory:
        scratch = Path(directory)
        (scratch / "user_data.sh").write_text(rendered, encoding="utf-8", newline="\n")
        subprocess.run([args.bash, "-n", "user_data.sh"], cwd=scratch, check=True)
        for name in ("docker-compose.yml", "nginx.conf"):
            match = re.search(rf"cat > {re.escape(name)} <<'EOF'\n(.*?)\nEOF", rendered, re.S)
            if not match:
                raise ValueError(f"Missing embedded {name}")
            (scratch / name).write_text(match.group(1) + "\n", encoding="utf-8")
        (scratch / ".env").write_text("DB_PASSWORD=synthetic-validation-only\n", encoding="utf-8")
        (scratch / "logging.env").write_text("INSTANCE_ID=i-00000000000000001\n", encoding="utf-8")
        config = subprocess.run(
            ["docker", "compose", "--env-file", ".env", "--env-file", "logging.env",
             "config", "--format", "json"],
            cwd=scratch, text=True, capture_output=True, check=True,
        )
        services = json.loads(config.stdout)["services"]
        assert set(services) == {"db", "fastapi", "nginx"}
        assert not services["db"].get("ports") and not services["fastapi"].get("ports")
        ports = services["nginx"]["ports"]
        assert len(ports) == 1 and str(ports[0]["published"]) == "80" and ports[0]["target"] == 80
        assert services["fastapi"]["environment"]["DB_HOST"] == "db"
        assert services["fastapi"]["environment"]["DB_PASSWORD"] == services["db"]["environment"]["POSTGRES_PASSWORD"]
        assert "/readyz" in " ".join(services["fastapi"]["healthcheck"]["test"])
        for name, service in services.items():
            logs = service["logging"]
            assert logs["driver"] == "awslogs"
            assert logs["options"]["awslogs-create-group"] == "false"
            assert logs["options"]["awslogs-group"] == "/aws/ec2/devops-lab/containers"
            assert logs["options"]["awslogs-stream"] == f"i-00000000000000001/{name}"
    print("Rendered bootstrap: bash syntax and Compose config passed (no containers started).")


if __name__ == "__main__":
    main()
