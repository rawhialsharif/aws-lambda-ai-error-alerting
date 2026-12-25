variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Prefix for the names of all resources."
  type        = string
  default     = "lambda-error-alerting"
}

variable "n8n_webhook_url" {
  description = "Production URL of the n8n webhook. Leave empty for the first apply, before n8n is configured."
  type        = string
  default     = ""

  validation {
    condition     = var.n8n_webhook_url == "" || can(regex("^https?://", var.n8n_webhook_url))
    error_message = "The webhook URL must start with http:// or https://."
  }
}

variable "retry_attempts" {
  description = "How many times Lambda retries a failed asynchronous invocation before raising an alert (0 to 2)."
  type        = number
  default     = 2

  validation {
    condition     = contains([0, 1, 2], var.retry_attempts)
    error_message = "Lambda supports 0, 1 or 2 retries."
  }
}
