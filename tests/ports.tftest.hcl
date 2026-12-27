mock_provider "docker" {}

# Test that a custom port is configured correctly
run "valid_external_port" {
  command = plan

  variables {
    external_port = 8782
  }

  assert {
    condition     = one(docker_container.web.ports).external == 8782
    error_message = "The container must use the specified external port."
  }

  assert {
    condition     = output.website_url == "http://localhost:8782"
    error_message = "The website URL must reflect the external port."
  }
}

# Test that an invalid port is rejected
run "invalid_external_port" {
  command = plan

  variables {
    external_port = 70000
  }

  expect_failures = [
    var.external_port
  ]
}