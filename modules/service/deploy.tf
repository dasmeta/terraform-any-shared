resource "helm_release" "service" {
  name       = var.name
  namespace  = var.namespace
  repository = var.repository
  chart      = var.chart
  version    = var.chart_version

  values = [
    yamlencode(var.helm_values)
  ]
}
