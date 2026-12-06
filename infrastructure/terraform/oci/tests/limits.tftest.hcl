# Variable validation rejects values above the Always Free limits (ADR-025).
# The provider is mocked, so no credentials are needed.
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

run "ocpus_above_2_is_rejected" {
  command = plan

  variables {
    ocpus = 3
  }

  expect_failures = [var.ocpus]
}

run "memory_above_12_gb_is_rejected" {
  command = plan

  variables {
    memory_in_gbs = 13
  }

  expect_failures = [var.memory_in_gbs]
}

run "boot_volume_above_200_gb_is_rejected" {
  command = plan

  variables {
    boot_volume_size_in_gbs = 201
  }

  expect_failures = [var.boot_volume_size_in_gbs]
}

run "the_limits_themselves_are_accepted" {
  command = plan

  variables {
    ocpus                   = 2
    memory_in_gbs           = 12
    boot_volume_size_in_gbs = 200
  }
}

run "ocpus_below_1_is_rejected" {
  command = plan

  variables {
    ocpus = 0
  }

  expect_failures = [var.ocpus]
}

run "memory_below_1_gb_is_rejected" {
  command = plan

  variables {
    memory_in_gbs = 0
  }

  expect_failures = [var.memory_in_gbs]
}

run "boot_volume_below_50_gb_is_rejected" {
  command = plan

  variables {
    boot_volume_size_in_gbs = 49
  }

  expect_failures = [var.boot_volume_size_in_gbs]
}
