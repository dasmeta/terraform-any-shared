locals {
  cronjob_api_ip = length(data.kubernetes_service_v1.cronjob_ingress) > 0 ? data.kubernetes_service_v1.cronjob_ingress[0].spec[0].cluster_ip : var.cronjob_api_ip

  cronjob_api_ports = toset([
    for url in [
      var.retention.enabled ? var.retention.api_url : null,
      local.notifications_enabled ? var.notifications.api_url : null,
    ] : try(tonumber(regex(":([0-9]+)/?$", url)[0]), 443) if url != null
  ])

  # Keep the original URL for TLS, links and the notification state namespace.
  cronjob_api_hosts = {
    for worker, url in {
      notifications = var.notifications.api_url
      retention     = var.retention.api_url
    } : worker => try(regex("^https://([a-z0-9.-]+)(?::[0-9]{1,5})?/?$", lower(url))[0], "")
  }

  cronjob_api_aliases = {
    for worker, host in local.cronjob_api_hosts : worker => (
      local.cronjob_api_ip != null && length(host) <= 253 && !can(cidrhost("${host}/32", 0)) &&
      alltrue([for label in split(".", host) : can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", label))])
      ? [{ ip = local.cronjob_api_ip, hostnames = [host] }] : []
    )
  }
}

data "kubernetes_service_v1" "cronjob_ingress" {
  count = var.cronjob_ingress_service != null && (var.retention.enabled || local.notifications_enabled) ? 1 : 0

  metadata {
    name      = var.cronjob_ingress_service.name
    namespace = var.cronjob_ingress_service.namespace
  }

  lifecycle {
    precondition {
      condition     = var.cronjob_api_ip == null
      error_message = "Set only one of cronjob_ingress_service and cronjob_api_ip."
    }
    postcondition {
      condition     = can(cidrhost("${self.spec[0].cluster_ip}/32", 0))
      error_message = "The selected ingress Service must exist and have a ClusterIP."
    }
    postcondition {
      condition = try(alltrue([
        for port in local.cronjob_api_ports :
        contains([for service_port in self.spec[0].port : service_port.port if service_port.protocol == "TCP"], port)
      ]), false)
      error_message = "The ingress Service must expose the HTTPS port of each enabled CronJob API URL over TCP (default 443)."
    }
  }
}
