variable "aws_region" {
  description = "AWS region for the Terraform state backend resources."
  type        = string
  default     = "ap-southeast-1"
}

variable "lock_table_name" {
  description = "DynamoDB table name used for Terraform state locking."
  type        = string
  default     = "devops-lab-terraform-locks"
}

variable "project_name" {
  description = "Project name used for tagging backend resources."
  type        = string
  default     = "devops-lab"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name used for Terraform state."
  type        = string

  validation {
    condition     = length(var.state_bucket_name) >= 3 && length(var.state_bucket_name) <= 63
    error_message = "state_bucket_name must be a globally unique S3 bucket name between 3 and 63 characters."
  }
}
