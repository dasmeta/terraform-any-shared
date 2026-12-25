# Feature specification: Pin the service Helm chart version

**Branch** `dmvp-11322-service-helm-contract`

**Tracking** [DMVP-11322](https://tutorbot.atlassian.net/browse/DMVP-11322)

**Module** `modules/service`

## User scenarios

An operator can pin the DasMeta `base` chart or a chart selected from an HTTPS or OCI repository to a specific version. An existing caller can upgrade the module without changing how the provider selects the chart version.

## Requirements

- **FR-001** Preserve the existing `chart`, `repository`, `name`, `namespace`, and `helm_values` inputs, defaults, and serialization.
- **FR-002** Provide optional top-level string `chart_version` with a null default. Pass an exact supplied version to `helm_release.version`. Reject blank, partial, range, and floating pins. Leave the provider argument unset when the input is omitted or null.
- **FR-006** Preserve the resource address, provider binding, and ordinary upgrade plan for existing callers.
- **FR-007** Extend the existing flat chart inputs with the approved `chart_version` input. Include a pinned Podinfo example, module docs, and an unreleased changelog entry.

## Acceptance checks

- **AC-01** Compare v4.4.1, omission, and explicit null against identical existing-release fixture state using the same provider. Require a no-op for default and custom chart callers, stable resource and provider addresses, and matching release values.
- **AC-02** Verify exact pins for the default `base` chart and HTTPS and OCI sources. Check invalid pins and validate the pinned Podinfo example.
