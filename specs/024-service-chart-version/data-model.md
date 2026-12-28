# Data model: Service chart version

This module has no application database or new persistence model. The entities describe input configuration, an existing Helm release and validation evidence.

## Chart selection

| Field | Type / default | Meaning and relationship |
| --- | --- | --- |
| `chart` | string / `"base"` | Existing chart name. |
| `repository` | string / `"https://dasmeta.github.io/helm/"` | Existing HTTPS or OCI chart source. |
| `chart_version` | nullable string / null | Optional exact pin forwarded to the selected chart's release version. |

Omission and explicit null select the same unpinned mode. A supplied valid exact string selects pinned mode without rewriting the string or changing source selection. Invalid input fails before an actionable plan; no lookup, fallback or normalization is introduced. See [contract](contracts/chart-version.md) for the validation grammar and examples.

## Release configuration

| Field | Existing shape | Invariant |
| --- | --- | --- |
| `name` | Required string | Same release identity. |
| `namespace` | Required string | Same existing namespace. |
| `helm_values` | Required `any` | Same single `yamlencode` document in `values`. |
| Resource address | `helm_release.service` within the caller's module address | No count/for_each, rename or moved block introduced. |
| Provider binding | Caller-supplied Helm provider, including aliases | Stable under source-switch parity comparisons. |
| Installed chart version | Provider/state value in synthetic fixture | Known baseline for real-provider no-op checks. |

One chart selection configures the existing release. No output or additional resource is created by the interface change.

## Configuration transitions

| From → to | Expected behavior |
| --- | --- |
| v4.4.1 → candidate with omission | No-op under identical supported comparison conditions. |
| v4.4.1 → candidate with explicit null | Same result as omission; baseline must itself be no-op. |
| Omission ↔ explicit null | Same provider selection semantics. |
| Unpinned → exact pin | Request that version; may change plan. Selecting the installed version is the documented starting point for parity, followed by plan review. |
| Pin A → pin B | May request a chart update; no guarantee of resource-level no-op. |
| Pinned → null/omission | Return to provider selection; not a guaranteed rollback. |
| Any configuration → invalid string | Variable-validation diagnostic; no fallback version. |

No transition is executed by this replay.

## Parity evidence record

A reproducible comparison records candidate/baseline source commits, Terraform version, exact provider version and lock file, identical caller inputs and call keys, synthetic fixture hashes before/after, per-release actions, full addresses/provider bindings and comparable release values. The three variants are baseline, omission and explicit null.

Historical records report Terraform 1.15.4 with Helm 2.17.0 and 3.1.1. The supplied Markdown does not contain raw evidence fields, so no missing checksums, timestamps or plan JSON are invented. [Replay evidence](replay-evidence.md) and [historical plan](historical/plan.md) retain those limits.

## Usage evidence

The pinned Podinfo example selects chart `podinfo`, repository `https://stefanprodan.github.io/podinfo`, version `6.9.1`, release `podinfo`, existing namespace `default` and `replicaCount = 2`. It demonstrates the input contract; it is not the parity fixture or a new deployment executed here.
