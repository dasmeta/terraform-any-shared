mock_provider "helm" {}

variables {
  retention = {
    enabled          = true
    api_url          = "https://defectdojo.example.com:8443"
    engagement_ids   = [7]
    api_token_secret = { name = "example-token" }
  }
  notifications = {
    api_url         = "https://defectdojo.example.com:8443/"
    engagement_ids  = [7]
    channels_secret = { name = "example-channels" }
  }
}

run "normal_dns_by_default" {
  command = plan

  assert {
    condition     = length(jsondecode(helm_release.notifications[0].values[0]).apiHostAliases) == 0 && length(jsondecode(helm_release.retention[0].values[0]).apiHostAliases) == 0
    error_message = "Normal DNS must be the default for all CronJobs."
  }
}

run "use_internal_ingress" {
  command = plan

  variables {
    cronjob_api_ip = "10.0.0.10"
  }

  assert {
    condition = alltrue([
      for values in [helm_release.notifications[0].values[0], helm_release.retention[0].values[0]] :
      jsondecode(values).apiHostAliases == [{ ip = "10.0.0.10", hostnames = ["defectdojo.example.com"] }] &&
      jsondecode(values).policy.api_url == "https://defectdojo.example.com:8443"
    ])
    error_message = "Alias only the DNS name, retaining the original HTTPS origin and port."
  }

  assert {
    condition     = jsondecode(helm_release.notifications[0].values[0]).policy.namespace == sha256(jsonencode([var.namespace, var.name, "https://defectdojo.example.com:8443"]))
    error_message = "Routing must preserve the identity of stored notification events."
  }
}

run "reject_service_name_instead_of_ip" {
  command = plan
  variables {
    cronjob_api_ip = "ingress.example.svc"
  }
  expect_failures = [var.cronjob_api_ip]
}

run "reject_unencrypted_origin_with_alias" {
  command = plan
  variables {
    cronjob_api_ip = "10.0.0.10"
    notifications  = {}
    retention = {
      enabled          = true
      api_url          = "http://defectdojo.example.com"
      engagement_ids   = [7]
      api_token_secret = { name = "example-token" }
    }
  }
  expect_failures = [helm_release.retention]
}

run "reject_ip_origin_with_alias" {
  command = plan
  variables {
    cronjob_api_ip = "10.0.0.10"
    retention      = {}
    notifications = {
      api_url          = "https://192.0.2.1"
      engagement_ids   = [7]
      channels_secret  = { name = "example-channels" }
      api_token_secret = { name = "example-token" }
    }
  }
  expect_failures = [helm_release.notifications]
}
