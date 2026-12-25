module "podinfo" {
  source = "../.."

  name          = "podinfo"
  namespace     = "default"
  repository    = "https://stefanprodan.github.io/podinfo"
  chart         = "podinfo"
  chart_version = "6.9.1"

  helm_values = {
    replicaCount = 2
  }
}
