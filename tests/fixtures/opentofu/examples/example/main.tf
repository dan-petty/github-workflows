terraform {
  required_version = ">= 1.17.2"
}

module "example" {
  source = "../../modules/example"

  name = var.name
}
