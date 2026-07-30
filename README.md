# AWS Terraform Lab

Hands-on AWS Infrastructure-as-Code lab using Terraform to provision a small FastAPI application environment on AWS.

This is a learning lab, not a production system. The goal is to practice practical AWS and Terraform fundamentals with public-safe documentation.

## Current Scope

Validated resources:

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

## Project Structure

```text
aws-terraform-lab/
|-- main.tf
|-- variables.tf
|-- outputs.tf
|-- terraform.tfvars.example
|-- scripts/
|   `-- user_data.sh
|-- .github/
|   `-- workflows/
|       |-- gitleaks.yml
|       `-- terraform.yml
|-- INCIDENTS.md
`-- README.md
```

## Prerequisites

- Terraform >= 1.5
- AWS account
- AWS CLI credentials configured locally
- Existing EC2 key pair in the target AWS region
- Your public IP address for SSH allow-listing

## Configure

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

## Deploy

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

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

```bash
terraform destroy
```

Destroy after testing to avoid unnecessary AWS cost.

## Security Notes

- SSH is restricted by `allowed_ssh_cidr`.
- `terraform.tfvars` is ignored by Git.
- Terraform state files are ignored by Git.
- No credentials should be committed.
- The app is exposed through Nginx on port `80`; FastAPI port `8000` is not public.

## CI

GitHub Actions runs:

- `terraform fmt -check -recursive`
- `terraform init -backend=false`
- `terraform validate`
- Gitleaks secret scan

## Current Limitations

- Single public subnet.
- Single EC2 instance.
- No ALB yet.
- No RDS yet.
- No private subnets yet.
- No remote backend yet.
- No Route 53 integration yet.
- No CloudWatch dashboard/alarms yet.

## Roadmap

Recommended next steps:

1. Add remote state with S3 and DynamoDB.
2. Add ALB and move HTTP entry point from EC2 public IP to ALB DNS.
3. Add private subnets.
4. Add RDS PostgreSQL in private subnets.
5. Restrict EC2 inbound traffic to ALB security group.
6. Add CloudWatch logs and alarms.
7. Add architecture diagram and cost notes.

## Learning Outcome

This lab supports the path from infrastructure operations to Cloud/DevOps by practicing:

- Terraform resource modeling
- AWS networking basics
- EC2 bootstrap automation
- Security group design
- CI validation for IaC
- Public-safe portfolio documentation

## Related Projects

- [DevOps FastAPI Lab](https://github.com/DerbSwag/Devops-fastapi-lab)
- [Proxmox k3s Infrastructure Lab](https://github.com/DerbSwag/proxmox-k8s-infra)
- [IT Automation Toolkit](https://github.com/DerbSwag/IT-Automation-Toolkit)

## License

MIT
