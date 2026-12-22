variable "aws_region" {
  description = "AWS region with at least two available standard Availability Zones"
  type        = string
  default     = "ap-southeast-1"
}

variable "instance_type" {
  description = "x86-64 EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "project_name" {
  description = "Resource name prefix (lowercase, up to 20 characters, excluding ALB reserved internal- prefix)"
  type        = string
  default     = "devops-lab"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,18}[a-z0-9]$|^[a-z]$", var.project_name)) && !startswith("${var.project_name}-alb", "internal-")
    error_message = "Use 1–20 lowercase letters, digits or hyphens; start with a letter and end with a letter or digit. The resulting ALB name must not begin with internal-."
  }
}

variable "vpc_cidr" {
  description = "IPv4 VPC CIDR"
  type        = string
  default     = "10.0.0.0/16"
  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && try(tonumber(split("/", var.vpc_cidr)[1]) >= 16 && tonumber(split("/", var.vpc_cidr)[1]) <= 28, false)
    error_message = "Use a valid IPv4 VPC CIDR with prefix /16 to /28."
  }
}

variable "public_subnet_cidrs" {
  description = "Two public IPv4 subnets in the VPC, one per AZ"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
  validation {
    condition     = length(var.public_subnet_cidrs) == 2 && length(distinct(var.public_subnet_cidrs)) == 2 && alltrue([for cidr in var.public_subnet_cidrs : can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 16 && tonumber(split("/", cidr)[1]) <= 27, false)])
    error_message = "Supply two distinct IPv4 CIDRs between /16 and /27 for the ALB."
  }
}

variable "private_subnet_cidrs" {
  description = "Two private IPv4 subnets in the VPC, one per AZ"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
  validation {
    condition     = length(var.private_subnet_cidrs) == 2 && length(distinct(var.private_subnet_cidrs)) == 2 && alltrue([for cidr in var.private_subnet_cidrs : can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 16 && tonumber(split("/", cidr)[1]) <= 28, false)])
    error_message = "Supply two distinct IPv4 CIDRs between /16 and /28."
  }
}

variable "allowed_http_cidr" {
  description = "Restricted IPv4 CIDR allowed to reach the HTTP lab ALB"
  type        = string
  validation {
    condition     = can(cidrnetmask(var.allowed_http_cidr)) && try(tonumber(split("/", var.allowed_http_cidr)[1]) >= 24, false)
    error_message = "Provide a restricted IPv4 CIDR /24 or narrower, preferably your public IP /32."
  }
}

variable "app_image" {
  description = "Public FastAPI GHCR image (use a reviewed immutable digest for reproducibility)"
  type        = string
  default     = "ghcr.io/derbswag/devops-fastapi-lab:latest"
  validation {
    condition     = can(regex("^ghcr\\.io/derbswag/devops-fastapi-lab(:[a-zA-Z0-9_.-]+|@sha256:[a-f0-9]{64})$", var.app_image))
    error_message = "Provide a public DevOps FastAPI lab image tag or SHA256 digest."
  }
}

variable "alarm_action_arns" {
  description = "Optional existing SNS topic ARNs for CloudWatch alarm notifications"
  type        = list(string)
  default     = []
}
