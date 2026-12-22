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

Set the Helm and Kubernetes providers in the caller. The module allows worker access to `opencti-server:80` and limits dependency ingress to the platform and the worker's AMQP connection. A separately managed proxy can reach the platform with an ingress policy scoped to its namespace and pod labels on TCP target port 4000. Configure publication separately.

| Input | Use |
| --- | --- |
| `namespace` | Dedicated caller-owned namespace. |
| `storage_class` | Explicit storage class supporting the five ReadWriteOnce claims. |
| `access` | Application base URL and bootstrap administrator email. Defaults to `http://localhost:18080` and `admin@opencti.invalid`. |
| `secrets` | Distinct names of Secrets already present in the namespace. |
| `search_identity` | Exact subject DNs of the node and separate security administrator certificates. |
| `requests` | Optional CPU and memory requests by component. Each override supplies both quantities. |
| `storage` | Optional capacity overrides by volume. |

| Component | CPU | Memory | PVC |
| --- | --- | --- | --- |
| `platform` | 2 | 8Gi | |
| `worker` | 1 | 128Mi | |
| `opensearch` | 2 | 8Gi | `opensearch` 20Gi |
| `rustfs` | 1 | 128Mi | `rustfs_data` 16Gi, `rustfs_logs` 10Gi |
| `rabbitmq` | 1 | 512Mi | `rabbitmq` 10Gi |
| `dragonfly` | 1 | 1Gi | `dragonfly` 16Gi |

Requests total 8 CPU and 17.75Gi of memory for the main containers. Allow headroom for init containers and Kubernetes overhead. The OpenSearch heap is 4Gi.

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

For Helm lint and template, export `local.helm_values` from `terraform console -var-file=tests/fixture.tfvars.json` and use release `opencti` and namespace `cti-fixture`. The fixture contains only synthetic names. The pinned chart renders OpenCTI 7.261207.0, OpenSearch 3.10.1, RabbitMQ 4.1.2, RustFS 1.0.7 and Dragonfly v2.1.0. Runtime image availability and digests, startup with actual Secrets and PKI, and persistence across restart require later verification.
