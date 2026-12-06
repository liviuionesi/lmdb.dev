# Plan with default variables against a mocked OCI provider. No credentials
# and no network are needed. mock_data gives the data sources the values the
# VM needs: one availability domain and one image.
mock_provider "oci" {
  mock_data "oci_identity_availability_domains" {
    defaults = {
      availability_domains = [{ name = "AD-1" }]
    }
  }

  mock_data "oci_core_images" {
    defaults = {
      images = [{ id = "ocid1.image.oc1..mock" }]
    }
  }
}

variables {
  region         = "eu-frankfurt-1"
  tenancy_ocid   = "ocid1.tenancy.oc1..mock"
  ssh_public_key = "ssh-ed25519 AAAAmock"
  alert_emails   = ["ops@example.com"]
}

run "default_plan_is_one_free_a1_vm_and_a_one_dollar_budget" {
  command = plan

  assert {
    condition     = module.cluster_k3s.instance_config.shape == "VM.Standard.A1.Flex"
    error_message = "The VM must use the Always Free Arm shape VM.Standard.A1.Flex."
  }

  assert {
    condition     = module.cluster_k3s.instance_config.ocpus == 2
    error_message = "The VM must have 2 OCPUs."
  }

  assert {
    condition     = module.cluster_k3s.instance_config.memory_in_gbs == 12
    error_message = "The VM must have 12 GB of memory."
  }

  assert {
    condition     = module.cluster_k3s.instance_config.boot_volume_size_in_gbs == 100
    error_message = "The boot volume must be 100 GB."
  }

  assert {
    condition     = module.budget_guard.budget_amount == 1
    error_message = "The budget must be 1 USD."
  }

  assert {
    condition     = length(module.budget_guard.alert_rule_types) == 2 && contains(module.budget_guard.alert_rule_types, "ACTUAL") && contains(module.budget_guard.alert_rule_types, "FORECAST")
    error_message = "The budget must have one ACTUAL and one FORECAST alert rule."
  }
}

# Non-default values must reach the VM and the budget. This fails if a
# module hardcodes a value or the root stops passing one on.
run "custom_values_reach_the_vm_and_the_budget" {
  command = plan

  variables {
    ocpus                   = 1
    memory_in_gbs           = 6
    boot_volume_size_in_gbs = 50
    budget_amount           = 7
  }

  assert {
    condition     = module.cluster_k3s.instance_config.ocpus == 1 && module.cluster_k3s.instance_config.memory_in_gbs == 6
    error_message = "ocpus and memory_in_gbs must reach the VM."
  }

  assert {
    condition     = module.cluster_k3s.instance_config.boot_volume_size_in_gbs == 50
    error_message = "boot_volume_size_in_gbs must reach the VM."
  }

  assert {
    condition     = module.budget_guard.budget_amount == 7
    error_message = "budget_amount must reach the budget."
  }
}
