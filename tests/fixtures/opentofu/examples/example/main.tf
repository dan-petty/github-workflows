terraform {
  required_version = ">= 1.6.0"
}

module "example" {
  source = "../../modules/example"

  name = var.name
}
