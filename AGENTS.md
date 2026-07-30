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
terraform.tfvars.example -> safe configuration template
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

## Security Rules

- Do not commit `terraform.tfvars`.
- Do not commit Terraform state files.
- Do not use `0.0.0.0/0` for SSH.
- Keep FastAPI port `8000` private; expose the app through Nginx on port `80`.
- Prefer remote state before team or multi-machine use.

## Roadmap

- Add Terraform remote state with S3 and DynamoDB.
- Add ALB.
- Add private subnets.
- Add RDS PostgreSQL.
- Add CloudWatch logs and alarms.
- Update README architecture after each major change.
