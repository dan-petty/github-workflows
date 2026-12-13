# The bake file of the test of the workflow image.yml (.github/workflows/image-caller.yml). The two
# targets stand for the images of a caller. Each tag is a local name: the workflow pushes nothing.
group "default" {
  targets = ["alpha", "beta-app"]
}

target "alpha" {
  context    = "tests/fixtures/image"
  dockerfile = "Dockerfile"
  target     = "alpha"
  tags       = ["image-check-alpha:ci"]
}

# The name has a hyphen, so the smoke stage gets the build argument BETA_APP_IMAGE.
target "beta-app" {
  context    = "tests/fixtures/image"
  dockerfile = "Dockerfile"
  target     = "beta-app"
  tags       = ["image-check-beta-app:ci"]
}
