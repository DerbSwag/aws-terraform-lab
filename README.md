# AWS Terraform Lab

Hands-on AWS Infrastructure-as-Code lab for a Docker/FastAPI application. The current design has been validated locally using Terraform and credential-free mocked plans. AWS deployment and live runtime verification are pending.

## Architecture

```mermaid
flowchart TB
    Client["Allowed client IPv4 CIDR"] -->|HTTP 80| ALB
    subgraph VPC["VPC"]
        subgraph Public["Public subnets · two AZs"]
            ALB["Application Load Balancer"]
            NAT["Single NAT Gateway + EIP (AZ 1)"]
        end
        subgraph Private["Private subnets · two AZs"]
            EC2["EC2 Ubuntu (AZ 1) · no public IP"]
            Reserve["Second private subnet · reserved"]
            subgraph Compose["Docker Compose on EC2"]
                Nginx["Nginx :80"] --> FastAPI["FastAPI :8000"] --> DB["PostgreSQL :5432"]
            end
            EC2 --> Compose
        end
        ALB -->|HTTP 80 /readyz| Nginx
        EC2 -->|outbound HTTP/HTTPS| NAT
    end
    NAT --> Internet["Internet / package and image registries"]
    EC2 -.->|instance role via NAT| SSM["Systems Manager"]
    Compose -.->|awslogs| CW["CloudWatch Logs"]
    ALB -.-> CWMetrics["CloudWatch alarms / dashboard"]
    EC2 -.-> CWMetrics
```

- Two public and two private subnets across two standard Availability Zones. The ALB is internet-facing; the EC2 app is private and receives HTTP only through its ALB security group.
- One NAT gateway provides outbound access for packages, registry pulls, SSM, and CloudWatch. The second private subnet is reserved for future expansion.
- Session Manager replaces inbound SSH and EC2 key pairs. An EC2 instance profile has the standard SSM core policy and permission to create streams/write logs only in the app log group.
- IMDSv2 is required, hop limit is one, and the EC2 root EBS volume is encrypted.
- Nginx is the only published container port. PostgreSQL and FastAPI use the internal Compose network; the database password is generated on the instance. The target group probes the database-backed `/readyz` endpoint.
- CloudWatch receives container logs through Docker's `awslogs` driver (14-day retention), three alarms for target health, target 5xx and EC2 status, and a dashboard with four widgets: ALB healthy targets, target 5xx, EC2 CPU and EC2 status-check failures. Optional existing SNS topic ARNs enable notifications.

## Local validation (no AWS credentials required)

Prerequisites: Terraform 1.17.3, Docker Compose, Python 3, Bash. The AWS provider is locked at 5.100.0.

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test -no-color
python3 scripts/check-bootstrap.py
terraform -chdir=remote-state init -backend=false
terraform -chdir=remote-state validate
```

The seven tests explicitly use mocked providers and plan only: two-AZ topology, private EC2, ALB ingress, IAM/log scope, all four dashboard metrics, and rejection of unrestricted HTTP, invalid subnet overlap/containment and reserved ALB names. The bootstrap check renders the shell template and validates Bash and Compose configuration without starting containers. See [remediation and validation](docs/REMEDIATION.md) for local results, remote CI evidence and limits.

## Configuration

For a future authorized AWS session, copy the example and replace the reserved example IP with your public IPv4 /32.

```bash
cp terraform.tfvars.example terraform.tfvars
```

```hcl
aws_region        = "ap-southeast-1"
project_name      = "devops-lab"
instance_type     = "t3.micro"
allowed_http_cidr = "203.0.113.10/32" # Replace with your public IP.
```

The default subnet CIDRs are public `10.0.1.0/24`, `10.0.2.0/24` and private `10.0.11.0/24`, `10.0.12.0/24` in `10.0.0.0/16`. If changing them, use four non-overlapping subnets within the VPC; public subnets must be at least /27. `allowed_http_cidr` must be a /24 or narrower. `project_name` must not equal `internal` or begin with `internal-` because AWS reserves that ALB prefix. Both `*.tfvars` and `*.tfvars.json` are ignored. The optional `app_image` accepts a tag or immutable digest of the public FastAPI lab image; its default `latest` is mutable.

Before any real deployment, review an actual AWS plan, resource quotas, cost, and operator permissions. The [execution plan](docs/AWS_TERRAFORM_EXECUTION_PLAN.md) and [runbook](RUNBOOK.md) provide the future verification sequence.

## Remote state

The separate `remote-state/` stack retains its S3 versioning, encryption, public access block, and legacy DynamoDB locking example. It must be bootstrapped and verified separately before state migration. Backend resources cannot be removed until dependent state is migrated, backed up, or its stack destroyed. See [runbook](RUNBOOK.md).

## Cost and limitations

This design creates chargeable NAT Gateway, public IPv4/EIP, ALB, EC2, EBS, CloudWatch usage and data transfer if applied. Review [AWS Pricing Calculator](https://calculator.aws/) for the selected region and intended runtime, and set a budget before deployment. Destroy test resources when finished.

One EC2 and one NAT are single points of failure despite the two-AZ subnet layout. PostgreSQL lives on the EC2's Compose volume and has no durable backup or RDS failover. Replacing the instance can lose lab data. HTTP is restricted to the allow-list; TLS, authentication, RDS, autoscaling and production change controls remain future work. Container images are mutable unless explicitly pinned. Logs may contain application data; use synthetic data only. SNS actions are disabled by default. Live ALB health, SSM connectivity, IAM enforcement and CloudWatch delivery are not established by mocked plans.

## Repository structure

- `network.tf` – VPC, public/private subnets, routing and NAT.
- `main.tf` – provider, AMI, private EC2 and bootstrap.
- `load_balancer.tf` – ALB, target group, listener and security group rules.
- `iam.tf` – EC2 instance role and profile.
- `monitoring.tf` – CloudWatch log group, alarms and dashboard.
- `tests/architecture.tftest.hcl` – credential-free plan tests.
- `scripts/user_data.sh`, `scripts/check-bootstrap.py` – bootstrap and config validation.
- `remote-state/` – independent backend example.

## Related projects

- [DevOps FastAPI Lab](https://github.com/DerbSwag/Devops-fastapi-lab)
- [Proxmox k3s Infrastructure Lab](https://github.com/DerbSwag/proxmox-k8s-infra)
- [IT Automation Toolkit](https://github.com/DerbSwag/IT-Automation-Toolkit)

MIT license.
