# RUNBOOK - aws-terraform-lab

AWS Infrastructure-as-Code learning lab for Terraform, VPC, EC2, Docker, FastAPI, Nginx, and remote state practice.

Updated: 2026-07-30

## Quick Reference

| Item | Value |
|------|-------|
| Cloud | AWS |
| IaC | Terraform |
| App stack | VPC, public subnet, EC2, Docker, FastAPI, Nginx |
| State backend | Optional S3 bucket and DynamoDB lock table |

## App Stack Procedures

### 1. Configure

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your AWS region, EC2 key pair, and restricted SSH CIDR.

### 2. Deploy With Local State

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

### 3. Access App

```bash
terraform output app_url
terraform output instance_public_ip
ssh -i ~/.ssh/key.pem ubuntu@<public-ip>
```

### 4. Destroy App Stack

```bash
terraform destroy
```

Destroy test resources after use to avoid unnecessary AWS cost.

## Remote State Procedures

### 1. Bootstrap Backend Resources

```bash
cd remote-state
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

Record the S3 bucket name, DynamoDB table name, and AWS region from `terraform output`.

### 2. Configure App Backend

Return to the repository root:

```bash
cd ..
cp backend.tf.example backend.tf
```

Edit `backend.tf` with the actual bucket, lock table, and region.

### 3. Migrate Existing Local State

```bash
terraform init -migrate-state
terraform plan
```

If prompted to copy state to the S3 backend, confirm only after checking the bucket, key, region, and DynamoDB table.

### 4. Destroy Order Warning

Use this order:

1. Destroy or migrate app stacks that use the backend.
2. Verify no active stack depends on the backend.
3. Destroy the `remote-state/` stack only after app state is safe.

Do not delete the S3 state bucket or DynamoDB lock table before the app stack is destroyed, migrated, or backed up.

## Troubleshooting

| Symptom | Check |
|---------|-------|
| `terraform init` fails | AWS credentials, provider download, backend config |
| State lock error | Existing Terraform run, DynamoDB lock table, interrupted apply |
| S3 bucket name error | Bucket names are globally unique; choose another name |
| EC2 unreachable | Security group, public IP, key pair, route table |
| App not reachable | Nginx container, Docker status, security group port 80 |
| FastAPI port 8000 unreachable | Expected; port 8000 is internal, use Nginx on port 80 |

## Secrets And Safety

- Do not commit AWS credentials.
- Do not commit SSH private keys.
- Do not commit `terraform.tfvars`.
- Do not commit Terraform state files.
- Do not use `0.0.0.0/0` for SSH.
- Treat `backend.tf` as environment-specific local configuration.

## Related Docs

- `README.md` - architecture, setup, and learning notes
- `backend.tf.example` - S3 backend template
- `remote-state/` - bootstrap stack for S3 state and DynamoDB locking
- `docs/AWS_TERRAFORM_EXECUTION_PLAN.md` - planned execution path from AWS account setup to ALB/RDS
