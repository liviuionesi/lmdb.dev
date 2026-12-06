variable "tenancy_ocid" {
  description = "OCID of the tenancy. OCI budgets are created in the root compartment."
  type        = string
}

variable "target_compartment_ocid" {
  description = "OCID of the compartment whose spend the budget watches."
  type        = string
}

variable "alert_emails" {
  description = "Email addresses notified when actual or forecast spend passes the budget."
  type        = list(string)

  validation {
    condition     = length(var.alert_emails) > 0
    error_message = "At least one alert email is required. The alert is the check that the VM stays free."
  }
}

variable "budget_amount" {
  description = "Monthly budget in USD. Low, so any real spend fires the alert."
  type        = number
  default     = 1
}

variable "tags" {
  description = "Free-form tags applied to the budget."
  type        = map(string)
  default     = {}
}
