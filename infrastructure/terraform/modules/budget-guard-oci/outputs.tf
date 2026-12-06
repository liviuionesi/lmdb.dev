output "budget_id" {
  description = "OCID of the budget."
  value       = oci_budget_budget.zero_spend.id
}

output "budget_amount" {
  description = "Amount of the budget as created, in USD."
  value       = oci_budget_budget.zero_spend.amount
}

output "alert_rule_types" {
  description = "Types of the alert rules attached to the budget."
  value       = [oci_budget_alert_rule.actual.type, oci_budget_alert_rule.forecast.type]
}
