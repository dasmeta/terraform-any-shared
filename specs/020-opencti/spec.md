# Reusable OpenCTI Community Edition module

DMVP-11215 owner decision 83425 authorizes the reusable module and offline verification. The initial consumer needs an internal CE deployment for up to five users and minimal data.

- Run one platform, worker, OpenSearch, RustFS, RabbitMQ and Dragonfly instance via the reviewed OpenCTI chart 4.0.10. Use an existing dedicated namespace, private Services and scoped backend ingress. Leave ingress publication, Authentik, account operations and shared cluster capacity to the delivery change.
- Reference existing Secrets by name and key. The platform and worker share the administrator token reference in v1. RabbitMQ password and cookie are separate. OpenSearch uses its native security plugin, verified HTTPS, trusted CA and a scoped application identity.
- Expose CPU and memory requests, storage class and volume sizes. Persist intelligence, attachments and dependency state on the primary volumes. Disable automatic intelligence expiry and preserve default internal stream retention.
- Supply concise module usage and Secret contracts. Verify the exact chart archive with synthetic inputs and no cluster access. Backup infrastructure, backup-based recovery, standalone playbooks and rollout remain outside this work.
