# AWS Terraform Execution Plan

Status: planned  
Last updated: 2026-07-30

This document tracks the practical execution plan for moving the AWS Terraform Lab from validated code and documentation to real AWS resources.

The lab should stay cost-aware, public-safe, and easy to destroy.

## Current Status

Completed:

- Phase 1: AWS Terraform Foundation
- Phase 2: Terraform Remote State code and documentation
- GitHub Actions validation for app stack and remote-state stack
- Gitleaks secret scan

Not yet applied on AWS:

- S3 backend bucket
- DynamoDB lock table
- EC2 app stack
- ALB
- RDS PostgreSQL

## Phase 0: AWS Account Preparation

Goal: prepare AWS safely before running `terraform apply`.

Tasks:

- Confirm AWS account access.
- Enable MFA for the root account.
- Create a cost budget or billing alert.
- Choose primary region: `ap-southeast-1`.
- Create or choose an EC2 key pair in the target region.

Validation:

```bash
aws sts get-caller-identity
aws configure list
terraform version
```

Safety notes:

- Do not use root credentials for Terraform.
- Do not commit AWS credentials, SSH keys, `.tfvars`, `backend.tf`, or state files.

## Phase 1: IAM For Terraform

Goal: create an IAM user or role for this lab.

Required access areas:

- S3 for remote state
- DynamoDB for state locking
- VPC, subnet, route table, internet gateway
- EC2, security groups, key pair lookup
- ALB later
- RDS later

Recommended approach:

- Start with a lab-only IAM principal.
- Use least privilege where practical.
- Rotate or delete access keys after the lab if not needed.

Validation:

```bash
aws sts get-caller-identity
aws s3 ls
```

## Phase 2: Apply Remote State

Goal: create the backend resources used by the app stack.

Commands:

```bash
cd remote-state
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
aws_region        = "ap-southeast-1"
project_name      = "devops-lab"
state_bucket_name = "globally-unique-state-bucket-name"
lock_table_name   = "devops-lab-terraform-locks"
```

Apply:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

Expected resources:

- S3 bucket with versioning
- S3 server-side encryption
- S3 public access block
- DynamoDB lock table with `LockID` hash key

Evidence to capture:

- `terraform output`
- S3 bucket exists
- DynamoDB table exists
- GitHub Actions still passing

## Phase 3: Migrate App Stack To Remote State

Goal: move the app stack from local state to S3 remote state with DynamoDB locking.

Commands:

```bash
cd ..
cp backend.tf.example backend.tf
```

Edit `backend.tf` with the actual values from Phase 2:

```hcl
bucket         = "YOUR_STATE_BUCKET"
region         = "ap-southeast-1"
dynamodb_table = "YOUR_LOCK_TABLE"
```

Migrate:

```bash
terraform init -migrate-state
terraform plan
```

Validation:

- Terraform initializes with S3 backend.
- Terraform plan is stable.
- State file appears in the S3 bucket.
- Locking works during Terraform operations.

Safety notes:

- Confirm bucket, key, region, and lock table before approving migration.
- Do not delete backend resources after migration unless the app state is destroyed, migrated, or backed up.

## Phase 4: Apply App Stack

Goal: deploy the current VPC, EC2, Docker, FastAPI, and Nginx lab stack.

Commands:

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform validate
terraform plan
terraform apply
terraform output
```

Validation:

```bash
terraform output app_url
curl "$(terraform output -raw app_url)"
```

Expected:

- EC2 instance is running.
- HTTP port `80` is reachable.
- FastAPI port `8000` is not public.
- SSH is restricted to `allowed_ssh_cidr`.

## Phase 5: ALB Lab

Goal: move public HTTP entry point from EC2 public IP to ALB DNS.

Scope:

- Add at least two public subnets across availability zones.
- Create ALB.
- Create target group.
- Create listener on port `80`.
- Split security groups:
  - `alb_sg`: receives HTTP from the internet.
  - `app_sg`: receives HTTP only from `alb_sg`.
- Output `alb_dns_name`.

Validation:

```bash
terraform output alb_dns_name
curl "http://$(terraform output -raw alb_dns_name)"
```

Security target:

- EC2 should no longer accept public HTTP directly from `0.0.0.0/0`.
- HTTP should flow through ALB.

## Phase 6: Private Subnet And RDS PostgreSQL

Goal: add a private database tier.

Scope:

- Add private subnets.
- Add DB subnet group.
- Add RDS PostgreSQL.
- Add DB security group.
- Allow database access only from the app security group.
- Use sensitive variables for DB credentials.
- Keep `.tfvars` ignored.

Validation:

- RDS is not publicly accessible.
- App tier can connect to RDS.
- DB security group does not allow public inbound access.

## Phase 7: Cleanup And Cost Control

Default cleanup order:

```bash
terraform destroy
cd remote-state
terraform destroy
```

Important rule:

Destroy app stacks first. Destroy `remote-state/` last.

Before destroying remote state:

- Confirm app stack no longer uses the backend.
- Confirm state has been backed up or is no longer needed.
- Confirm no other lab branch or machine depends on the same bucket/table.

## Portfolio Notes

Public-safe wording:

- Use "hands-on AWS IaC lab".
- Use "remote state bootstrap pattern".
- Use "ALB/RDS planned practice" until resources are actually applied and validated.

Avoid:

- Real AWS account IDs
- Access keys
- Private IPs or office IPs
- Real backend bucket names if they identify the account or person
- Screenshots with account details

## Next Action

When ready to continue:

1. Prepare AWS account and budget alert.
2. Configure AWS CLI credentials.
3. Apply `remote-state/` only.
4. Migrate app stack state.
5. Start ALB implementation.
