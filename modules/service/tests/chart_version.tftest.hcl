mock_provider "helm" {}

variables {
  name      = "example"
  namespace = "default"

  helm_values = {
    replicaCount = 2
  }
}

run "pin_default_chart" {
  command = plan

  variables {
    chart_version = "1.2.3"
  }

  assert {
    condition = (
      helm_release.service.chart == "base" &&
      helm_release.service.repository == "https://dasmeta.github.io/helm/" &&
      helm_release.service.version == "1.2.3"
    )
    error_message = "The chart pin must reach the existing default chart."
  }
}

run "pin_https_chart" {
  command = plan

  variables {
    chart         = "podinfo"
    repository    = "https://stefanprodan.github.io/podinfo"
    chart_version = "6.9.1"
  }

  assert {
    condition = (
      helm_release.service.name == "example" &&
      helm_release.service.namespace == "default" &&
      helm_release.service.chart == "podinfo" &&
      helm_release.service.repository == "https://stefanprodan.github.io/podinfo" &&
      helm_release.service.version == "6.9.1" &&
      helm_release.service.values == tolist([yamlencode(var.helm_values)])
    )
    error_message = "The HTTPS chart pin must preserve release identity, source, and values."
  }
}

run "pin_oci_chart" {
  command = plan

  variables {
    chart         = "example"
    repository    = "oci://registry.example.com/charts"
    chart_version = "1.2.3-rc.1+build.2"
  }

  assert {
    condition = (
      helm_release.service.chart == "example" &&
      helm_release.service.repository == "oci://registry.example.com/charts" &&
      helm_release.service.version == "1.2.3-rc.1+build.2"
    )
    error_message = "The OCI chart and exact version must reach the Helm provider unchanged."
  }
}

run "pin_v_prefixed_chart" {
  command = plan

  variables {
    chart_version = "v1.17.2"
  }

  assert {
    condition     = helm_release.service.version == "v1.17.2"
    error_message = "An exact version with a v prefix must reach the Helm provider unchanged."
  }
}

run "reject_empty_version" {
  command = plan

  variables {
    chart_version = ""
  }

  expect_failures = [var.chart_version]
}

run "reject_padded_version" {
  command = plan

  variables {
    chart_version = " 1.2.3 "
  }

  expect_failures = [var.chart_version]
}

run "reject_whitespace_only_version" {
  command = plan

  variables {
    chart_version = "   "
  }

  expect_failures = [var.chart_version]
}

run "reject_wildcard_version" {
  command = plan

  variables {
    chart_version = "1.2.x"
  }

  expect_failures = [var.chart_version]
}

run "reject_range" {
  command = plan

  variables {
    chart_version = ">= 1.2.3"
  }

  expect_failures = [var.chart_version]
}

run "reject_partial_version" {
  command = plan

  variables {
    chart_version = "1.2"
  }

  expect_failures = [var.chart_version]
}

run "reject_floating_tag" {
  command = plan

  variables {
    chart_version = "latest"
  }

  expect_failures = [var.chart_version]
}
