# Tasks

- [x] Trace R6 requirements, Jira decisions and the pinned chart.
- [x] Implement the private pinned release, resource requests and persistent volumes with scoped Secret references and verified OpenSearch HTTPS.
- [x] Document module inputs, the search bootstrap contract and offline verification.
- [x] Verify the final Terraform and Helm configuration with synthetic inputs.

## Verification

- Terraform formatting, validation, and two mocked plans passed with Helm providers 2.17.0 and 3.2.0 and Kubernetes provider 2.38.0.
- The reviewed chart archive matched the R6 SHA-256. Helm lint and template passed for Kubernetes 1.27.16. Manifest assertions covered six replicas across six workloads, five persistent claims, scoped ingress selectors, private Services, TLS checks, credential references, and retention settings.
- Runtime image availability and digests, secure first startup, effective OpenSearch permissions, application traffic, retention and restart durability await an authorized rehearsal.

## Review follow-up

- [x] Add OpenCTI CI for generated documentation, mocked plans, and NetworkPolicy-to-chart compatibility.
- [x] Add typed resource limits and reject settings that undersize the fixed OpenSearch heap.

Four mocked tests and the chart policy check passed locally with Helm providers 2.17.0 and 3.2.0. Generated documentation matches the pinned formatter.

- [x] Reject undersized CPU and memory limits during planning. Verify equivalent quantities and partial limit overrides. Six mocked plans passed with Helm providers 2.17.0 and 3.2.0.
