# Research: Service chart version planning replay

**Date**: 2026-12-25. This research occurred after the module implementation. Sources are local code, the active specification, constitution/module-development references and the three supplied historical documents. A read-only research agent reviewed the design and evidence; it ran no Terraform commands and changed no files.

## 1. Consumer interface

**Decision**: Retain one flat nullable string `chart_version`, default null.

**Rationale**: The user explicitly preserves the historical approved exception. Existing `chart` and `repository` are flat inputs. The addition provides one common version-selection choice without changing the wrapper's responsibility.

**Alternatives considered**: Grouped component migration would enlarge the approved interface; a hard-coded chart version would alter omission behavior; introducing `configs` or `extra_configs` would add unrelated features. All are excluded.

**Evidence**: [spec](spec.md), [historical plan](historical/plan.md), `modules/service/variables.tf`.

## 2. Release mapping and omission

**Decision**: Keep `version = var.chart_version` on the existing `helm_release.service`; no normalization, fallback or address mapping.

**Rationale**: The historical design uses null as the absent resource argument. Local v4.4.1 source lacks an explicit version argument; the candidate forwards the null-default input. Equivalent source shape is a design basis, while actual no-op compatibility requires the real-provider comparison below.

**Alternatives considered**: `coalesce` or a default pin would change selection semantics. Replacing/recounting the resource or changing module call keys would invalidate address parity.

**Evidence**: Local Git v4.4.1 `modules/service/deploy.tf` and current source; historical null-semantics rationale is preserved without claiming new external verification.

## 3. Exact version validation

**Decision**: Preserve the implemented exact-version grammar: three numeric components without leading zeroes except zero itself, optionally followed by dot-separated alphanumeric/hyphen prerelease identifiers and build identifiers.

**Rationale**: This accepts `1.2.3` and the exercised `1.2.3-rc.1+build.2` while rejecting empty, whitespace, partial, range, wildcard and floating inputs. Supplied strings pass through unchanged.

**Alternatives considered**: Trimming whitespace silently changes the input; accepting constraints or `latest` defeats exact pinning; expanding to a stricter or broader SemVer grammar would change the already-approved implementation. Do not describe the current regex as a complete strict SemVer validator.

**Evidence**: `modules/service/variables.tf`; [contract](contracts/chart-version.md). Syntax acceptance is distinct from a chart being present or retrievable.

## 4. Provider/tooling scope

**Decision**: Preserve the lack of module-level Terraform/Helm constraints. Retain historical Terraform 1.15.4 and Helm 2.17.0 / 3.1.1 as reported test selections; keep the example's Helm `~> 3.0` selection local to the example.

**Rationale**: No version floor change is needed by the approved design. Historical evidence reports the Helm version field working for both selected provider majors. Test-runner capabilities must not become a new consumer compatibility floor.

**Alternatives considered**: Installing/upgrading tooling or restricting providers during a planning replay is unnecessary. Inferring all-version support from the reported matrix is unsupported. New cloud-module sourcing and direct-resource scaffolding do not apply to an existing Helm wrapper.

**Evidence**: Current module file inventory, pinned example setup and [historical verification](historical/plan.md).

## 5. Compatibility proof

**Decision**: Preserve a three-way real-provider comparison: v4.4.1, candidate omitted and candidate explicit null, against identical read-only synthetic existing-release state.

**Rationale**: Require a baseline no-op, both candidate no-ops, stable resource addresses/provider bindings and equality of release identity/source/serialized values/computed version. Keep exact Terraform/provider selections, lock files, root call names and keys constant. Use refresh-disabled local plans and before/after fixture checksums. Cover default singleton plus custom keyed/aliased calls.

**Alternatives considered**: Mock-only tests can conceal omitted-version behavior through computed values. Comparing independently named module calls confounds source compatibility with address changes. Live clusters/state are unnecessary and prohibited for this replay.

**Evidence**: Historical matrix reports two no-op releases per variant under each provider. Raw plans/fixtures were not supplied. A synthetic Kubernetes endpoint is required if provider initialization otherwise contacts a cluster.

## 6. Forwarding versus retrieval

**Decision**: Separate input forwarding checks from controlled chart retrieval; retain the original two-version isolated HTTPS/OCI test design as an unverified test obligation.

**Rationale**: The historical real-provider plans reported Podinfo 6.9.1 with HTTPS and OCI sources but explicitly did not test a controlled two-version registry. They do not establish actual retrieval.

**Alternatives considered**: Marking retrieval complete from the planned version field overstates evidence. Adding a registry feature to the module is unrelated; fixture infrastructure belongs only to isolated validation.

**Evidence**: [Historical plan](historical/plan.md), final verification paragraph; [quickstart](quickstart.md).

## 7. Documentation and existing coverage

**Decision**: Preserve Podinfo 6.9.1 example, basic omission example, generated input reference and Unreleased / Added entry. Explain chart version versus Terraform module release version and possible plan changes when adopting a pin.

**Rationale**: Consumers need no migration when omitting the input. An explicit pin may legitimately request a chart upgrade. Example and test surfaces remain independent.

**Alternatives considered**: A breaking-change guide would imply a migration that this feature does not require. Reworking legacy examples or CI is unrelated scope.

**Evidence**: Current module docs/example/changelog and historical tests. Eight current test runs cover three positives and empty/padded/range/partial/latest negatives. Separate whitespace-only and wildcard test runs are missing from the reported evidence.

## Resolution and limits

All product/design questions are resolved by the approved bounded scope. Outstanding raw evidence, retrieval coverage, two negative categories, CI enforcement and release ownership are evidence/delivery limitations, not permission to add features or claim tests ran. [Replay evidence](replay-evidence.md) retains provenance; [plan](plan.md) records initial and post-design gates.
