terraform {
  required_version = ">= 1.6.6"
}

module "example" {
  source = "../../modules/example"

  name = var.name
}
