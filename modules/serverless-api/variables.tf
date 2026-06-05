variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days (kept short to avoid storage creep)."
  type        = number
  default     = 7
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
