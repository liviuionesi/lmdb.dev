# Zero-spend tripwire, OCI side. Same intent as modules/budget-guard-aws:
# alert at 100% of a 1 USD monthly budget, on actual and on forecast spend.
resource "oci_budget_budget" "zero_spend" {
  compartment_id = var.tenancy_ocid
  amount         = var.budget_amount
  reset_period   = "MONTHLY"
  display_name   = "lmdb-budget-guard"
  description    = "Zero-spend tripwire for the Always Free VM (ADR-025)."
  target_type    = "COMPARTMENT"
  targets        = [var.target_compartment_ocid]
  freeform_tags  = var.tags
}

resource "oci_budget_alert_rule" "actual" {
  budget_id      = oci_budget_budget.zero_spend.id
  display_name   = "lmdb-actual-spend"
  type           = "ACTUAL"
  threshold      = 100
  threshold_type = "PERCENTAGE"
  recipients     = join(",", var.alert_emails)
  message        = "Actual spend passed the budget. Check for resources outside the Always Free limits."
  freeform_tags  = var.tags
}

resource "oci_budget_alert_rule" "forecast" {
  budget_id      = oci_budget_budget.zero_spend.id
  display_name   = "lmdb-forecast-spend"
  type           = "FORECAST"
  threshold      = 100
  threshold_type = "PERCENTAGE"
  recipients     = join(",", var.alert_emails)
  message        = "Forecast spend passes the budget. Check for resources outside the Always Free limits."
  freeform_tags  = var.tags
}
