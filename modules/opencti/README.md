# OpenCTI Community Edition

Deploys OpenCTI CE and its worker with bundled OpenSearch, RustFS, RabbitMQ and Dragonfly. Each component runs as one replica. The module pins the OpenCTI chart at 4.0.10 and uses a fixed release name, `opencti`, once per dedicated namespace. It creates ClusterIP Services and ingress NetworkPolicies. Supply an existing namespace with a CNI that enforces those policies. [Chart release](https://github.com/devops-ia/helm-opencti/releases/tag/v4.0.10)

## Usage

```hcl
module "opencti" {
  source = "./modules/opencti"

  namespace     = "cti"
  storage_class = "rwo-volumes"

  access = {
    base_url    = "https://cti.example.com"
    admin_email = "cti-admin@example.com"
  }

  secrets = {
    platform          = "cti-platform"
    rustfs            = "cti-objects"
    rabbitmq_password = "cti-broker-password"
    rabbitmq_cookie   = "cti-broker-cookie"
    dragonfly         = "cti-cache"
    search_app        = "cti-search-app"
    search_tls        = "cti-search-tls"
    search_ca         = "cti-search-ca"
    search_security   = "cti-search-security"
  }

  search_identity = {
    node_dn  = "CN=cti-search-node,O=Example"
    admin_dn = "CN=cti-search-operator,O=Example"
  }
}
```

Set the Helm and Kubernetes providers in the caller. The module allows worker access to `opencti-server:80` and limits dependency ingress to the platform and the worker's AMQP connection. A separately managed proxy can reach the platform with an ingress policy scoped to its namespace and pod labels on TCP target port 4000. Configure publication separately. Only the search connection uses in-cluster TLS. RabbitMQ, RustFS and Dragonfly use authenticated plaintext on their allowed ingress ports. The module permits egress.

| Input | Use |
| --- | --- |
| `namespace` | Dedicated caller-owned namespace. |
| `storage_class` | Explicit storage class supporting the five ReadWriteOnce claims. |
| `access` | Application base URL and bootstrap administrator email. Defaults to `http://localhost:18080` and `admin@opencti.invalid`. |
| `secrets` | Distinct names of Secrets already present in the namespace. |
| `search_identity` | Exact subject DNs of the node and separate security administrator certificates. |
| `requests` | Optional CPU and memory requests by component. Each override supplies both quantities. |
| `storage` | Optional capacity overrides by volume. |
| `limits` | Optional CPU and memory limits per component. Terraform rejects limits below their corresponding requests during planning when the quantities are known. |

| Component | CPU | Memory | PVC |
| --- | --- | --- | --- |
| `platform` | 2 | 8Gi | |
| `worker` | 1 | 128Mi | |
| `opensearch` | 2 | 8Gi | `opensearch` 20Gi |
| `rustfs` | 1 | 128Mi | `rustfs_data` 16Gi, `rustfs_logs` 10Gi |
| `rabbitmq` | 1 | 512Mi | `rabbitmq` 10Gi |
| `dragonfly` | 1 | 1Gi | `dragonfly` 16Gi |

Requests total 8 CPU and 17.75Gi of memory for the main containers. Allow headroom for init containers and Kubernetes overhead. The OpenSearch heap is 4Gi and requires a memory request of at least 8Gi (expressed in Gi or Mi).

## Secret contract

Provision the Secrets using your existing secret management system. Terraform receives names and key references. Preserve the platform encryption key and other identities across compatible upgrades and restarts.

| `secrets` field | Required data keys |
| --- | --- |
| `platform` | `admin-password`, `admin-token` (UUID, shared by platform and worker), `encryption-key` (base64-encoded 32-byte key), `health-key` (URL-safe) |
| `rustfs` | `RUSTFS_ACCESS_KEY`, `RUSTFS_SECRET_KEY`. Keep this Secret dedicated because the RustFS chart imports it as environment variables. |
| `rabbitmq_password` | `rabbitmq-password` for the broker's `user` login |
| `rabbitmq_cookie` | `rabbitmq-erlang-cookie` |
| `dragonfly` | `password` |
| `search_app` | `username`, `password` for the scoped application identity |
| `search_tls` | `tls.crt` (node certificate and chain), `tls.key` (PEM PKCS#8), `ca.crt` (trust chain) |
| `search_ca` | `ca.crt` (trust chain only) |
| `search_security` | Complete OpenSearch 3.10.1 security YAML directory, including `config.yml`, `internal_users.yml`, `roles.yml` and `roles_mapping.yml` |

Give the OpenSearch node certificate the SAN `opensearch-cluster-master.<namespace>.svc`. If the certificate specifies extended key usages, include both server and client authentication for transport. Keep the separate security administrator private key with the operator. OpenCTI verifies the node hostname and CA. Search readiness checks for HTTP 401 over verified HTTPS using the same hostname. [OpenSearch TLS configuration](https://docs.opensearch.org/3.10/security/configuration/tls/)

Supply a complete native security configuration with HTTP basic authentication against the internal user database and anonymous authentication disabled. Define the application user with the matching password hash and map it to a dedicated role. Scope index read, write and management rights to `opencti*` and grant the cluster, template and Index State Management policy get and write operations needed by OpenCTI. Keep security administration and snapshot permissions with separate operator identities. Verify the effective application policy against first startup, indexing and querying during an authorized rehearsal. The chart mounts the entire security directory and OpenSearch seeds it into an empty security index. Updating the Kubernetes Secret alone does not update an initialized security index. [OpenSearch security YAML and initialization](https://docs.opensearch.org/3.10/security/configuration/yaml/)

## Persistence

OpenCTI disables automatic intelligence expiry and relies on the default internal stream retention. Keep the RustFS attachment bucket free of expiration rules. Dragonfly uses periodic local persistence on its own data volume. Preserve the original claims during routine recovery and check chart and storage compatibility before changes. Permanent primary volume loss can be unrecoverable.

## Offline verification

Run from this module directory with Terraform 1.7+ for mocked tests. Use the reviewed chart archive with SHA-256 `22552648d4e2eda723da35172693b45311976517523d07c76f44146b08eda5d2`.

```sh
terraform init -backend=false
terraform validate
terraform test -var-file=tests/fixture.tfvars.json
```

Run `python3 tests/check_render.py /path/to/opencti-4.0.10.tgz` with Helm and PyYAML installed. It verifies the archive checksum, lints and renders the chart, and checks policy selectors and ports against the rendered workloads and Services. Run this check whenever upgrading the chart. The pinned chart renders OpenCTI 7.261207.0, OpenSearch 3.10.1, RabbitMQ 4.1.2, RustFS 1.0.7 and Dragonfly v2.1.0. Runtime image availability and digests, startup with actual Secrets and PKI, and persistence across restart require later verification.

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3, < 2.0 |
| <a name="requirement_helm"></a> [helm](#requirement\_helm) | >= 2.0, < 4.0 |
| <a name="requirement_kubernetes"></a> [kubernetes](#requirement\_kubernetes) | ~> 2.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_helm"></a> [helm](#provider\_helm) | >= 2.0, < 4.0 |
| <a name="provider_kubernetes"></a> [kubernetes](#provider\_kubernetes) | ~> 2.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [helm_release.this](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |
| [kubernetes_network_policy_v1.component_ingress](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/network_policy_v1) | resource |
| [kubernetes_network_policy_v1.namespace_ingress](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/network_policy_v1) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access"></a> [access](#input\_access) | OpenCTI URL and initial administrator identity. | <pre>object({<br/>    base_url    = optional(string, "http://localhost:18080") # URL used in generated links.<br/>    admin_email = optional(string, "admin@opencti.invalid")  # Initial administrator email.<br/>  })</pre> | `{}` | no |
| <a name="input_limits"></a> [limits](#input\_limits) | Optional container CPU and memory limits by component. Each limit must accommodate its request. | <pre>object({<br/>    platform   = optional(map(string), {}) # OpenCTI platform container.<br/>    worker     = optional(map(string), {}) # OpenCTI worker container.<br/>    opensearch = optional(map(string), {}) # OpenSearch container.<br/>    rustfs     = optional(map(string), {}) # RustFS container.<br/>    rabbitmq   = optional(map(string), {}) # RabbitMQ container.<br/>    dragonfly  = optional(map(string), {}) # Dragonfly container.<br/>  })</pre> | `{}` | no |
| <a name="input_namespace"></a> [namespace](#input\_namespace) | Existing dedicated namespace where the OpenCTI release and Secrets reside. | `string` | n/a | yes |
| <a name="input_requests"></a> [requests](#input\_requests) | Override CPU and memory requests per component using Kubernetes quantities. | <pre>object({<br/>    platform   = optional(map(string), { cpu = "2", memory = "8Gi" })   # OpenCTI platform container.<br/>    worker     = optional(map(string), { cpu = "1", memory = "128Mi" }) # OpenCTI worker container.<br/>    opensearch = optional(map(string), { cpu = "2", memory = "8Gi" })   # OpenSearch container.<br/>    rustfs     = optional(map(string), { cpu = "1", memory = "128Mi" }) # RustFS container.<br/>    rabbitmq   = optional(map(string), { cpu = "1", memory = "512Mi" }) # RabbitMQ container.<br/>    dragonfly  = optional(map(string), { cpu = "1", memory = "1Gi" })   # Dragonfly container.<br/>  })</pre> | `{}` | no |
| <a name="input_search_identity"></a> [search\_identity](#input\_search\_identity) | Distinguished names for OpenSearch transport and security administration. | <pre>object({<br/>    node_dn  = string # Subject DN of the server certificate.<br/>    admin_dn = string # Subject DN of a separate OpenSearch security administrator certificate.<br/>  })</pre> | n/a | yes |
| <a name="input_secrets"></a> [secrets](#input\_secrets) | Names of existing Secrets in the release namespace. See README for keys. | <pre>object({<br/>    platform          = string # Admin password and UUID token, encryption key, and health key.<br/>    rustfs            = string # Dedicated RustFS access and secret key.<br/>    rabbitmq_password = string # RabbitMQ password only.<br/>    rabbitmq_cookie   = string # RabbitMQ Erlang cookie only.<br/>    dragonfly         = string # Dragonfly password.<br/>    search_app        = string # Scoped OpenSearch application username and password.<br/>    search_tls        = string # OpenSearch server certificate, private key, and CA.<br/>    search_ca         = string # CA-only trust bundle mounted in OpenCTI.<br/>    search_security   = string # Complete native OpenSearch security YAML files.<br/>  })</pre> | n/a | yes |
| <a name="input_storage"></a> [storage](#input\_storage) | Requested capacity of the primary persistent volumes. | <pre>object({<br/>    opensearch  = optional(string, "20Gi") # OpenSearch indices.<br/>    rustfs_data = optional(string, "16Gi") # RustFS objects and attachments.<br/>    rustfs_logs = optional(string, "10Gi") # RustFS logs.<br/>    rabbitmq    = optional(string, "10Gi") # RabbitMQ state.<br/>    dragonfly   = optional(string, "16Gi") # Dragonfly local persistence files.<br/>  })</pre> | `{}` | no |
| <a name="input_storage_class"></a> [storage\_class](#input\_storage\_class) | Storage class for all five primary volumes. | `string` | n/a | yes |

## Outputs

No outputs.
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->