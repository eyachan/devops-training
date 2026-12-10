variable "bucket_name" {
  description = "Globally unique bucket name"
  type        = string
}

variable "noncurrent_version_expiration" {
  description = "Days before old object versions are deleted"
  type        = number
  default     = 30
}

variable "force_destroy" {
  description = "Allow terraform destroy on a non-empty bucket (fine for a lab)"
  type        = bool
  default     = true
}
