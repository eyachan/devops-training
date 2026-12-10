variable "region" {
  description = "AWS region name (LocalStack accepts any real region)"
  type        = string
  default     = "eu-west-3" # Paris
}

variable "project" {
  description = "Prefix for every resource name"
  type        = string
  default     = "devops-lab"
}

variable "environment" {
  description = "Environment name: dev, staging, prod"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "localstack_endpoint" {
  description = "LocalStack edge URL"
  type        = string
  default     = "http://localhost:4566"
}
