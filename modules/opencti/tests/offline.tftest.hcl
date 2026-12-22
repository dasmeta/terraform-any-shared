mock_provider "helm" {}
mock_provider "kubernetes" {}

run "private_single_node_values" {
  command = plan

  assert {
    condition = (
      helm_release.this.version == "4.0.10" &&
      helm_release.this.namespace == var.namespace &&
      helm_release.this.create_namespace == false &&
      yamldecode(helm_release.this.values[0]).ingress.enabled == false
    )
    error_message = "Keep the chart pinned and the release private in the caller's namespace."
  }

  assert {
    condition = (
      yamldecode(helm_release.this.values[0]).envFromSecrets.APP__ADMIN__TOKEN ==
      yamldecode(helm_release.this.values[0]).worker.envFromSecrets.OPENCTI_TOKEN
    )
    error_message = "The worker and platform must reference the same admin token."
  }

  assert {
    condition = (
      yamldecode(helm_release.this.values[0]).env.ELASTICSEARCH__URL == "https://opensearch-cluster-master.${var.namespace}.svc:9200" &&
      yamldecode(helm_release.this.values[0]).env.ELASTICSEARCH__SSL__REJECT_UNAUTHORIZED == "true" &&
      yamldecode(helm_release.this.values[0]).opensearch.securityConfig.config.securityConfigSecret == var.secrets.search_security
    )
    error_message = "Search requires native security and verified HTTPS."
  }

  assert {
    condition = (
      length(kubernetes_network_policy_v1.namespace_ingress.spec[0].ingress) == 0 &&
      length(kubernetes_network_policy_v1.component_ingress["rabbitmq"].spec[0].ingress) == 2 &&
      length(kubernetes_network_policy_v1.component_ingress) == 5
    )
    error_message = "Default-deny ingress and component-specific access policies must be present."
  }
}

run "reject_reused_broker_secret" {
  command = plan

  variables {
    secrets = merge(
      jsondecode(file("tests/fixture.tfvars.json")).secrets,
      { rabbitmq_cookie = "broker-pass" }
    )
  }

  expect_failures = [var.secrets]
}
