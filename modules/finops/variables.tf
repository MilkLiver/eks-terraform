variable "name" {
  type        = string
  description = "Budget name."
}

variable "monthly_budget_limit_usd" {
  type        = number
  description = "Monthly budget limit in USD."

  validation {
    condition     = var.monthly_budget_limit_usd > 0
    error_message = "monthly_budget_limit_usd must be greater than zero."
  }
}

variable "notification_email" {
  type        = string
  description = "Optional email address for budget notifications."
  default     = ""
}

variable "actual_threshold_percent" {
  type        = number
  description = "Actual spend threshold percentage."
  default     = 80
}

variable "forecasted_threshold_percent" {
  type        = number
  description = "Forecasted spend threshold percentage."
  default     = 100
}
