# AWS Terraform Lab

Hands-on AWS Infrastructure-as-Code lab using Terraform to provision a small FastAPI application environment on AWS.

This is a learning lab, not a production system. The goal is to practice practical AWS and Terraform fundamentals with public-safe documentation.

## Current Scope

Validated resources and patterns:

- VPC
- Public subnet
- Internet Gateway
- Public route table
- Security Group
- EC2 Ubuntu instance
- Docker and Docker Compose bootstrap through EC2 user data
- FastAPI container
- Nginx reverse proxy container
- Terraform outputs for public IP, public DNS, app URL, and VPC ID
- Remote state bootstrap example with S3 and DynamoDB
- GitHub Actions checks for Terraform formatting and validation
- Gitleaks secret scanning

## Current Architecture

```text
Internet
  |
  v
Internet Gateway
  |
  v
VPC
  |
  v
Public Subnet
  |
  v
EC2 Ubuntu
  |
  +-- Docker Compose
        |
        +-- Nginx :80
        +-- FastAPI :8000 internal to the instance/container runtime
```

Public access:

- HTTP: port `80`
- SSH: port `22`, restricted by `allowed_ssh_cidr`

Port `8000` is not opened publicly. Nginx is the public entry point.

## Remote State Pattern

The app stack can start with local state for learning. For team use, multi-machine work, or realistic Terraform practice, migrate to remote state.

This repository includes a separate `remote-state/` bootstrap stack that creates:

- S3 bucket for Terraform state
- S3 bucket versioning
- S3 server-side encryption
- S3 public access block
- DynamoDB table for state locking

The backend resources are intentionally separate from the app stack. Do not delete the backend before the app stack state is migrated, backed up, or destroyed.

## Project Structure

```text
aws-terraform-lab/
|-- main.tf
|-- variables.tf
|-- outputs.tf
|-- backend.tf.example
|-- terraform.tfvars.example
|-- remote-state/
|   |-- main.tf
|   |-- variables.tf
|   |-- outputs.tf
|   `-- terraform.tfvars.example
|-- scripts/
|   `-- user_data.sh
|-- .github/
|   `-- workflows/
|       |-- gitleaks.yml
|       `-- terraform.yml
|-- INCIDENTS.md
|-- RUNBOOK.md
`-- README.md
```

## Prerequisites

- Terraform >= 1.5
- AWS account
- AWS CLI credentials configured locally
- Existing EC2 key pair in the target AWS region
- Your public IP address for SSH allow-listing

## Configure App Stack

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
aws_region       = "ap-southeast-1"
project_name     = "devops-lab"
instance_type    = "t3.micro"
key_name         = "YOUR_KEY_PAIR_NAME"
allowed_ssh_cidr = "YOUR_PUBLIC_IP/32"
```

Do not use `0.0.0.0/0` for SSH.

## Deploy With Local State

Use this path first if you are learning Terraform basics.

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

## Bootstrap Remote State

Create backend resources separately:

```bash
cd remote-state
cp terraform.tfvars.example terraform.tfvars
```

Edit `remote-state/terraform.tfvars` and choose a globally unique S3 bucket name.

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

## Migrate App Stack To Remote State

Return to the repository root:

```bash
cd ..
cp backend.tf.example backend.tf
```

Edit `backend.tf`:

```hcl
bucket         = "YOUR_STATE_BUCKET"
region         = "ap-southeast-1"
dynamodb_table = "YOUR_LOCK_TABLE"
```

Then migrate state:

```bash
terraform init -migrate-state
terraform plan
```

If Terraform asks to copy existing state to the new backend, review the target bucket/table and confirm only when correct.

## Access

```bash
terraform output app_url
terraform output instance_public_ip
```

SSH:

```bash
ssh -i your-key.pem ubuntu@$(terraform output -raw instance_public_ip)
```

## Destroy

Destroy the app stack first:

```bash
terraform destroy
```

If remote state is enabled, destroy or migrate all app stacks that use the backend before deleting the `remote-state/` stack.

```bash
cd remote-state
terraform destroy
```

Destroy after testing to avoid unnecessary AWS cost.

## Security Notes

- SSH is restricted by `allowed_ssh_cidr`.
- `terraform.tfvars` is ignored by Git.
- Terraform state files are ignored by Git.
- `backend.tf` is ignored by Git and should be environment-specific.
- No credentials should be committed.
- The app is exposed through Nginx on port `80`; FastAPI port `8000` is not public.
- Do not delete remote state resources before confirming all dependent app state is safe.

## CI

GitHub Actions runs:

- `terraform fmt -check -recursive`
- `terraform init -backend=false` for the app stack
- `terraform validate` for the app stack
- `terraform init -backend=false` for the remote-state stack
- `terraform validate` for the remote-state stack
- Gitleaks secret scan

## Current Limitations

- Single public subnet.
- Single EC2 instance.
- No ALB yet.
- No RDS yet.
- No private subnets yet.
- Remote backend bootstrap is provided, but migration is manual.
- No Route 53 integration yet.
- No CloudWatch dashboard/alarms yet.

## Roadmap

Recommended next steps:

1. Add ALB and move HTTP entry point from EC2 public IP to ALB DNS.
2. Add private subnets.
3. Add RDS PostgreSQL in private subnets.
4. Restrict EC2 inbound traffic to ALB security group.
5. Add CloudWatch logs and alarms.
6. Add architecture diagram and cost notes.

Execution plan:

- [AWS Terraform Execution Plan](docs/AWS_TERRAFORM_EXECUTION_PLAN.md)

## Learning Outcome

This lab supports the path from infrastructure operations to Cloud/DevOps by practicing:

- Terraform resource modeling
- AWS networking basics
- EC2 bootstrap automation
- Security group design
- Terraform remote state and locking concepts
- CI validation for IaC
- Public-safe portfolio documentation

## Related Projects

- [DevOps FastAPI Lab](https://github.com/DerbSwag/Devops-fastapi-lab)
- [Proxmox k3s Infrastructure Lab](https://github.com/DerbSwag/proxmox-k8s-infra)
- [IT Automation Toolkit](https://github.com/DerbSwag/IT-Automation-Toolkit)

## License

MIT
