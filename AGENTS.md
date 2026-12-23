# AGENTS.md

## Project Overview

AWS Infrastructure-as-Code learning lab with a two-AZ VPC, public ALB, private EC2, NAT egress, Docker Compose (FastAPI, Nginx, local PostgreSQL), SSM instance profile and CloudWatch. This is an isolated learning design, not production infrastructure. Remote state remains a separate S3/DynamoDB bootstrap example.

## Architecture and conventions

- `network.tf`: VPC, public/private subnets, routes and NAT.
- `load_balancer.tf`: ALB, target group, listener, restricted ingress and egress.
- `main.tf`: provider, private EC2, encrypted EBS, IMDSv2 and user data.
- `iam.tf`, `monitoring.tf`: instance role, logs, alarms and dashboard.
- `variables.tf`, `outputs.tf`: validated inputs, ALB URL and SSM outputs.
- `tests/architecture.tftest.hcl`: mocked plan tests. Keep tests credential-free and plan-only.
- `scripts/user_data.sh`, `scripts/check-bootstrap.py`: bootstrap and config checks.

## Validation

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test -no-color
python3 scripts/check-bootstrap.py
terraform -chdir=remote-state init -backend=false
terraform -chdir=remote-state validate
```

Commit provider lock files; avoid committing local Terraform artifacts. Update README, runbook and remediation/incident evidence for meaningful changes. Report actual test results and limitations.

## Security Rules

- Real AWS plan/account access, apply, state migration, and destroy must follow user authorization and reviewed plans.
- Do not commit HCL or JSON tfvars (including auto-loaded files), AWS credentials, Terraform state/plan files, or runtime passwords.
- Keep EC2 private, access through SSM, and keep application/database ports internal to Compose.
- The ALB HTTP listener must be limited to a restricted client IPv4 CIDR. The app security group accepts HTTP only from the ALB group.
- Limit role permissions to SSM core functionality and writing logs in the app group. Use IMDSv2 and encrypted root EBS.
- Keep lab data synthetic; never publish internal data/logs.
- Do not destroy remote-state resources until dependent state is destroyed, migrated or backed up.
- Document cost and single-instance/single-NAT limitations; no automatic deployment.
