mock_provider "helm" {}
mock_provider "kubernetes" {}

variables {
  runner_name               = "example"
  runner_tags               = "example"
  runner_registration_token = "glrt-placeholder"
}

run "default_chart" {
  command = plan

  assert {
    condition     = helm_release.gitlab_runner.version == "0.94.2"
    error_message = "The default chart must be 0.94.2."
  }
}

run "pinned_chart" {
  command = plan

  variables {
    chart_version = "0.67.1"
  }

  assert {
    condition     = helm_release.gitlab_runner.version == "0.67.1"
    error_message = "Consumers must be able to pin an older chart."
  }
}
