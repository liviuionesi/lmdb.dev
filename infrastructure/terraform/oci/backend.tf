terraform {
  required_version = ">= 1.12"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 7.0"
    }
  }

  # Remote state in an OCI Object Storage bucket. Only `key` is set here.
  # bucket, namespace and region are supplied at `terraform init` with
  # -backend-config, so no tenancy detail is committed. See backend.hcl.example.
  backend "oci" {
    key = "lmdb-oci.tfstate"
  }
}

# Credentials come from the environment or ~/.oci/config, as for the AWS
# provider. Nothing secret is stored in this repo.
provider "oci" {
  region = var.region
}
