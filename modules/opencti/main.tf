locals {
  chart_version = "4.0.10"
  search_host   = "opensearch-cluster-master.${var.namespace}.svc"
  helm_values = templatefile("${path.module}/values.yaml.tftpl", {
    base_url      = var.access.base_url
    admin_email   = var.access.admin_email
    storage_class = var.storage_class
    storage       = var.storage
    resources = {
      for component, requests in var.requests :
      component => merge(
        { requests = requests },
        length(var.limits[component]) == 0 ? {} : { limits = var.limits[component] }
      )
    }
    secrets     = var.secrets
    search_host = local.search_host
    search      = var.search_identity
  })
}

resource "helm_release" "this" {
  name             = "opencti"
  namespace        = var.namespace
  create_namespace = false
  repository       = "https://devops-ia.github.io/helm-opencti"
  chart            = "opencti"
  version          = local.chart_version
  timeout          = 1200
  wait             = true

  values = [local.helm_values]

  lifecycle {
    precondition {
      condition     = length(local.invalid_limits) == 0
      error_message = "Resource limits must use valid Kubernetes quantities and be at least their requests. Check ${join(", ", local.invalid_limits)}."
    }
  }

  depends_on = [kubernetes_network_policy_v1.namespace_ingress, kubernetes_network_policy_v1.component_ingress]
}
