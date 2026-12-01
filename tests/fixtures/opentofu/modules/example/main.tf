terraform {
  required_version = ">= 1.6.0"
}

# terraform_data is a resource of the OpenTofu core, so the module needs no provider, no registry
# and no cloud credential.
resource "terraform_data" "example" {
  input = var.name
}
