# Terraform Remote State Bootstrap

This directory creates backend resources for the main AWS Terraform lab.

Resources:

- S3 bucket for Terraform state
- S3 bucket versioning
- S3 server-side encryption
- S3 public access block
- DynamoDB table for Terraform state locking

## Configure

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and choose a globally unique S3 bucket name:

```hcl
aws_region        = "ap-southeast-1"
project_name      = "devops-lab"
state_bucket_name = "devops-lab-terraform-state-123456789012"
lock_table_name   = "devops-lab-terraform-locks"
```

## Deploy

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

## Use With App Stack

Copy the root `backend.tf.example` to `backend.tf` and replace the bucket/table values with the outputs from this stack.

```bash
cd ..
cp backend.tf.example backend.tf
terraform init -migrate-state
```

## Destroy Warning

Do not destroy this stack while another Terraform stack still depends on its S3 bucket or DynamoDB lock table.

Safe order:

1. Destroy or migrate app stacks using the backend.
2. Verify state is no longer needed in the bucket.
3. Destroy this `remote-state/` stack.
