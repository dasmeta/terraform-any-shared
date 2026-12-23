locals {
  # These selectors mirror the Services rendered by chart 4.0.10.
  platform_selector = {
    "app.kubernetes.io/instance" = "opencti"
    "app.kubernetes.io/name"     = "opencti"
    "opencti.component"          = "server"
  }
  worker_selector = merge(local.platform_selector, { "opencti.component" = "worker" })
  component_ingress = {
    platform = {
      selector = local.platform_selector
      ingress  = [{ source = local.worker_selector, ports = [4000] }]
    }
    opensearch = {
      selector = { "app.kubernetes.io/instance" = "opencti", "app.kubernetes.io/name" = "opensearch" }
      ingress  = [{ source = local.platform_selector, ports = [9200] }]
    }
    rustfs = {
      selector = { "app.kubernetes.io/instance" = "opencti", "app.kubernetes.io/name" = "rustfs" }
      ingress  = [{ source = local.platform_selector, ports = [9000] }]
    }
    rabbitmq = {
      selector = { "app.kubernetes.io/instance" = "opencti", "app.kubernetes.io/name" = "rabbitmq" }
      ingress = [
        { source = local.platform_selector, ports = [5672, 15672] },
        { source = local.worker_selector, ports = [5672] },
      ]
    }
    dragonfly = {
      selector = { "app.kubernetes.io/instance" = "opencti", "app.kubernetes.io/name" = "redis" }
      ingress  = [{ source = local.platform_selector, ports = [6379] }]
    }
  }
}

resource "kubernetes_network_policy_v1" "namespace_ingress" {
  metadata {
    name      = "opencti-namespace-ingress"
    namespace = var.namespace
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]
  }
}

resource "kubernetes_network_policy_v1" "component_ingress" {
  for_each = local.component_ingress

  metadata {
    name      = "opencti-${each.key}-ingress"
    namespace = var.namespace
  }

  spec {
    pod_selector {
      match_labels = each.value.selector
    }
    policy_types = ["Ingress"]

    dynamic "ingress" {
      for_each = each.value.ingress
      content {
        from {
          pod_selector {
            match_labels = ingress.value.source
          }
        }

        dynamic "ports" {
          for_each = ingress.value.ports
          content {
            protocol = "TCP"
            port     = tostring(ports.value)
          }
        }
      }
    }
  }
}
