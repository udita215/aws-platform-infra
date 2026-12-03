variable "project" {
  description = "Project name, used as the prefix for resource names."
  type        = string
  default     = "platform"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project))
    error_message = "project must be lowercase kebab-case, 2-21 characters, starting with a letter."
  }
}

variable "environments" {
  description = "Environments that each get their own state bucket."
  type        = set(string)
  default     = ["dev", "prod"]

  validation {
    condition     = length(var.environments) > 0 && alltrue([for e in var.environments : can(regex("^[a-z][a-z0-9]{1,9}$", e))])
    error_message = "Each environment must be lowercase letters/digits, 2-10 characters, starting with a letter (e.g. dev, prod)."
  }
}

variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "owner" {
  description = "Team or person responsible for these resources (Owner tag)."
  type        = string
  default     = "platform-team"
}

variable "noncurrent_version_retention_days" {
  description = "Days to keep old versions of state files before deleting them."
  type        = number
  default     = 90

  validation {
    condition     = var.noncurrent_version_retention_days >= 1
    error_message = "noncurrent_version_retention_days must be at least 1."
  }
}
