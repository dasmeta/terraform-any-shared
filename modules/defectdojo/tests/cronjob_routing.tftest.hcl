mock_provider "helm" {}

mock_provider "kubernetes" {
  mock_data "kubernetes_service_v1" {
    defaults = {
      spec = [{
        cluster_ip = "10.0.0.20"
        port       = [{ port = 8443, protocol = "TCP" }]
      }]
    }
  }
}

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
    condition     = length(data.kubernetes_service_v1.cronjob_ingress) == 0
    error_message = "DNS and explicit IP modes must skip Service discovery."
  }

  assert {
    condition     = length(jsondecode(helm_release.notifications[0].values[0]).apiHostAliases) == 0 && length(jsondecode(helm_release.retention[0].values[0]).apiHostAliases) == 0
    error_message = "Normal DNS must be the default for all CronJobs."
  }
}

run "use_internal_ingress" {
  command = plan

  assert {
    condition     = length(data.kubernetes_service_v1.cronjob_ingress) == 0
    error_message = "DNS and explicit IP modes must skip Service discovery."
  }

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

run "discover_service_for_both_origins" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
  }
  assert {
    condition = (
      data.kubernetes_service_v1.cronjob_ingress[0].metadata[0].name == "edge" &&
      data.kubernetes_service_v1.cronjob_ingress[0].metadata[0].namespace == "gateway"
    )
    error_message = "Look up the Service selected by the caller."
  }
  assert {
    condition = alltrue([
      for value in [helm_release.notifications[0].values[0], helm_release.retention[0].values[0]] :
      jsondecode(value).apiHostAliases == [{ ip = "10.0.0.20", hostnames = ["defectdojo.example.com"] }] &&
      jsondecode(value).policy.api_url == "https://defectdojo.example.com:8443"
    ])
    error_message = "Both releases must use the ClusterIP and retain their HTTPS URLs."
  }
}

run "discover_default_https_port_for_retention_only" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "ingress-controller", namespace = "ingress" }
    notifications           = {}
    retention = {
      enabled          = true
      api_url          = "https://dojo.example.com"
      engagement_ids   = [7]
      api_token_secret = { name = "example-token" }
    }
  }
  override_data {
    target = data.kubernetes_service_v1.cronjob_ingress
    values = {
      spec = [{ cluster_ip = "10.0.0.21", port = [{ port = 443, protocol = "TCP" }] }]
    }
  }
  assert {
    condition     = jsondecode(helm_release.retention[0].values[0]).apiHostAliases == [{ ip = "10.0.0.21", hostnames = ["dojo.example.com"] }]
    error_message = "Default to TCP/443 for HTTPS without an explicit port."
  }
}

run "notifications_only_with_implicit_enablement" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
    retention               = {}
    notifications = {
      api_url          = "https://alerts.example.com:8443"
      engagement_ids   = [7]
      channels_secret  = { name = "example-channels" }
      api_token_secret = { name = "example-token" }
    }
  }
  assert {
    condition     = jsondecode(helm_release.notifications[0].values[0]).apiHostAliases == [{ ip = "10.0.0.20", hostnames = ["alerts.example.com"] }]
    error_message = "A configured channel must enable discovery even when retention is disabled."
  }
}

run "no_discovery_without_scheduled_jobs" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
    notifications           = {}
    retention               = {}
  }
  assert {
    condition     = length(data.kubernetes_service_v1.cronjob_ingress) == 0
    error_message = "Disabled workers must not require an ingress Service."
  }
}

run "reject_invalid_service_reference" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "", namespace = "not/a/namespace" }
  }
  expect_failures = [var.cronjob_ingress_service]
}

run "reject_conflicting_routes" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
    cronjob_api_ip          = "10.0.0.12"
  }
  expect_failures = [data.kubernetes_service_v1.cronjob_ingress]
}

run "reject_headless_service" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
  }
  override_data {
    target = data.kubernetes_service_v1.cronjob_ingress
    values = {
      spec = [{ cluster_ip = "None", port = [{ port = 8443, protocol = "TCP" }] }]
    }
  }
  expect_failures = [data.kubernetes_service_v1.cronjob_ingress]
}

run "reject_missing_tcp_port" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "edge", namespace = "gateway" }
  }
  override_data {
    target = data.kubernetes_service_v1.cronjob_ingress
    values = {
      spec = [{
        cluster_ip = "10.0.0.22"
        port       = [{ port = 443, protocol = "TCP" }, { port = 8443, protocol = "UDP" }]
      }]
    }
  }
  expect_failures = [data.kubernetes_service_v1.cronjob_ingress]
}

run "reject_empty_service_response" {
  command = plan
  variables {
    cronjob_ingress_service = { name = "missing", namespace = "gateway" }
  }
  override_data {
    target = data.kubernetes_service_v1.cronjob_ingress
    values = { spec = [] }
  }
  expect_failures = [data.kubernetes_service_v1.cronjob_ingress]
}
