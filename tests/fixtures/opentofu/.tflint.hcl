# The tflint settings of the fixture of the reusable workflow opentofu.yml: all rules of the
# terraform ruleset, which tflint bundles, so `tflint --init` downloads no plugin.
plugin "terraform" {
  enabled = true
  preset  = "all"
}
