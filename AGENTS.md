# AGENTS.md

## Project Overview

AWS Infrastructure-as-Code learning lab using Terraform.

Current scope:

- VPC
- Public subnet
- Internet Gateway
- Route table
- Security Group
- EC2 Ubuntu instance
- Docker Compose bootstrap
- FastAPI and Nginx containers
- Optional remote state bootstrap using S3 and DynamoDB

This is a hands-on AWS IaC lab, not a production system.

## Tech Stack

- Terraform HCL
- AWS VPC, EC2, Security Groups, Internet Gateway
- Docker and Docker Compose
- Bash user data
- GitHub Actions

## Architecture

```text
main.tf                  -> VPC, subnet, route table, security group, EC2
variables.tf             -> input variables
outputs.tf               -> public IP, DNS, app URL, VPC ID
backend.tf.example       -> S3 backend template for the app stack
terraform.tfvars.example -> safe configuration template
remote-state/            -> bootstrap stack for S3 state and DynamoDB locking
scripts/user_data.sh     -> EC2 bootstrap script
.github/workflows/       -> CI and secret scanning
```

## Commands

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform destroy
```

Remote state bootstrap:

```bash
cd remote-state
terraform init
terraform validate
terraform plan
terraform apply
```

## Security Rules

- Do not commit `terraform.tfvars`.
- Do not commit Terraform state files.
- Do not use `0.0.0.0/0` for SSH.
- Keep FastAPI port `8000` private; expose the app through Nginx on port `80`.
- Prefer remote state before team or multi-machine use.
- Do not destroy `remote-state/` before dependent app state is migrated, backed up, or destroyed.

## Roadmap

- Add ALB.
- Add private subnets.
- Add RDS PostgreSQL.
- Add CloudWatch logs and alarms.
- Update README architecture after each major change.
