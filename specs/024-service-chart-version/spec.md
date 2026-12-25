# Feature Specification: Service chart version pinning

**Feature Branch**: `dmvp-11322-service-helm-contract` (existing; unchanged)
**Created**: 2026-12-25 (specification replay date)
**Status**: Ready for planning replay
**Input**: Replay DMVP-11322 at PR 95, limited to optional flat `chart_version`, omitted/null parity with v4.4.1, exact pins, validation, Podinfo example and documentation. Implementation already exists; historical tests are not newly executed tests.

## Module Context *(mandatory)*

- **Target Module Path**: `modules/service` in `dasmeta/terraform-any-shared`.
- **Tracking**: DMVP-11322; PR 95. This replay uses local inputs and does not update remote records.
- **Related Files In Scope**: Existing `modules/service/variables.tf`, `modules/service/deploy.tf`, `modules/service/README.md`, `modules/service/tests/chart_version.tftest.hcl`, `modules/service/examples/pinned-chart/{0-setup.tf,1-example.tf,README.md}`, legacy `modules/service/examples/basic/`, and root `CHANGELOG.md` are feature context. Only workflow artifacts under `specs/024-service-chart-version/` are edited in this replay. No repository automation changes are in scope.
- **Upstream Baseline**: Existing service Helm chart wrapper; published v4.4.1 at `9253eec60e9f03af6bf918197aa16a553caf38ac`. Preserve the DasMeta `base` chart and existing repository defaults; allow existing custom HTTPS and OCI chart selection.
- **Requested Interface Change**: One optional top-level string, `chart_version`, with a null default. Existing inputs, outputs, defaults, provider requirements, release identity and values remain compatible. An explicit pin may select a different chart version and therefore change rendered resources.
- **Breaking Change / Interface Widening**: No breaking change or broader pass-through. The user explicitly retains the approved flat input alongside existing flat `chart` and `repository`; this bounded exception overrides the module skill's grouped-component guidance. No grouped input migration is included.
- **Chronology**: Implementation exists at checkout HEAD `b48f0d34c8dac57bc7cd0a6d7022d29f90cd0664`. This specify execution is after implementation and PR creation. The prior package is historical input, not evidence that this replay preceded implementation. See [replay evidence](replay-evidence.md).

## Clarifications

### Session 2026-12-25

The installed `speckit.clarify` workflow was executed after the existing implementation. No critical ambiguities detected worth formal clarification; zero questions were asked or answered. The user confirmed that the product decisions in `../prior-chart-spec` are approved. The optional flat input, omitted/null parity with v4.4.1, exact pins, validation, Podinfo example and documentation remain the complete scope. Historical verification reports remain attributed evidence, with their coverage limits preserved in [replay evidence](replay-evidence.md).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Upgrade without changing an existing release (Priority: P1)

An operator upgrading from v4.4.1 can leave chart-version selection unchanged by omitting `chart_version` or setting it to null.

**Why this priority**: Existing users must not receive an unintended chart upgrade or release replacement merely by adopting the module change.

**Independent Test**: Compare baseline, omitted-input and explicit-null plans against the same existing-release fixture with identical caller inputs and tool versions, for default and custom charts. Each baseline must itself be a no-op.

**Acceptance Scenarios**:

1. **Given** an existing default-chart release with a no-op v4.4.1 baseline, **When** the updated module is used with `chart_version` omitted, **Then** the release plan remains a no-op with identical release values, resource address and provider binding.
2. **Given** the same caller and fixture, **When** `chart_version` is explicitly null, **Then** its result matches both omission and v4.4.1.
3. **Given** a custom-chart caller using a keyed module call and aliased provider, **When** the same omitted/null comparisons are made, **Then** source selection, release identity, values, address and provider binding remain unchanged and both plans are no-ops.

### User Story 2 - Select an exact chart version (Priority: P2)

An operator can pin one exact version of either the default chart or an already-supported custom chart, independently of the Terraform module release version.

**Why this priority**: Explicit selection lets operators control chart upgrades without changing the established service configuration.

**Independent Test**: Check exact pins for the default chart, an HTTPS source and an OCI source; check valid prerelease/build forms and invalid input categories separately.

**Acceptance Scenarios**:

1. **Given** a default-chart caller, **When** it supplies `1.2.3`, **Then** that exact version is requested while the chart, repository, release identity and values remain unchanged.
2. **Given** a custom HTTPS or OCI chart source, **When** a caller supplies a complete exact version, **Then** the selected source and version are preserved without rewriting the pin; supported prerelease/build forms such as `1.2.3-rc.1+build.2` are accepted.
3. **Given** a blank, whitespace-only, whitespace-padded, partial, wildcard, range or floating alias value, **When** the configuration is validated, **Then** it is rejected with a diagnostic explaining that an exact version or omission is required.

### User Story 3 - Adopt pinning from documented usage (Priority: P3)

An operator can follow a pinned Podinfo example and understand when a pin preserves or changes an existing release.

**Why this priority**: A small example and precise documentation make the new choice usable without introducing new configuration concepts.

**Independent Test**: Review and validate the Podinfo example against the module interface; compare its documented version and prerequisites with the usage files and input reference.

**Acceptance Scenarios**:

1. **Given** the documented provider setup and an existing namespace, **When** a reader uses the pinned Podinfo example, **Then** the example selects Podinfo `6.9.1` and validates without undocumented configuration steps.
2. **Given** the module documentation, **When** a reader chooses between omission, null and an exact pin, **Then** it explains provider-selected behavior, chart version versus module version, and that adopting a different pin can change the upgrade plan.
3. **Given** an existing release, **When** a reader seeks parity while adopting a pin, **Then** the documentation directs them to select its installed chart version and review the plan; it does not promise every explicit pin is a no-op.

### Edge Cases

- Omission and explicit null must be equivalent; neither substitutes a hard-coded chart version.
- An empty string is invalid, not another spelling of omission.
- Partial versions such as `1.2`, wildcards such as `1.2.x`, constraints such as `>= 1.2.3`, and aliases such as `latest` are not exact pins.
- A syntactically valid pin does not guarantee that a repository contains that version. Existing source-resolution failures remain applicable; no lookup or fallback feature is added.
- Supported prerelease and build suffixes pass through unchanged; do not imply broader version grammar than the approved exact-version contract.
- An explicit pin different from the installed version can legitimately change the plan. The no-op guarantee applies to omitted/null compatibility cases.
- Mocked version values alone do not prove existing-release parity or real chart retrieval.

## Requirements *(mandatory)*

### Functional Requirements

Historical requirement identifiers are retained for continuity with the existing plan and tasks.

- **FR-001**: Preserve existing `chart`, `repository`, `name`, `namespace` and `helm_values` inputs, requiredness, defaults and serialization. Pinning MUST NOT alter source selection, identity or values except for the selected chart version. Acceptance: Stories 1 and 2.
- **FR-002**: Provide only the optional flat string `chart_version`, default null. Omission and null MUST retain existing provider selection; a supplied exact version MUST be requested unchanged. Reject blank, padded, partial, wildcard, range and floating values with a useful diagnostic. Accept supported complete prerelease/build forms. Acceptance: Stories 1 and 2 and the listed edge cases.
- **FR-006**: Preserve resource addresses, provider bindings and ordinary upgrade plans for existing callers that omit the input or use null, relative to v4.4.1 under identical comparison conditions. Acceptance: Story 1.
- **FR-007**: Retain the narrow flat chart interface; include the pinned Podinfo example, module input/usage documentation and an Unreleased changelog entry describing the additive capability. Retain the legacy example that omits the pin. Acceptance: Story 3 and documentation review.

### Compatibility & Delivery Requirements

- **CDR-001**: Limit the feature to the files and consumer behavior named in Module Context. Exclude grouped configuration objects, new outputs, provider/version floor changes, chart-value restructuring, new deployment controls and unrelated housekeeping.
- **CDR-002**: Preserve the existing upstream chart wrapper; no new module or direct-resource replacement is required.
- **CDR-003 / AC-01**: Compare v4.4.1, omitted and explicit-null variants using identical read-only existing-release fixtures and identical tool/provider versions. Cover default and custom charts, singleton and keyed calls, and provider aliases. Require baseline and candidate no-ops, matching release values and addresses/bindings, and unchanged fixture checksums.
- **CDR-004 / AC-02**: Verify exact pin forwarding for default, HTTPS and OCI charts, accepted suffix forms, invalid input diagnostics, example validation, formatting and generated documentation. Preserve the historical distinction between forwarding evidence and actual retrieval evidence. Any later validation must record command outcomes rather than infer success from permissive CI.
- **CDR-005**: Existing omitted/null callers require no migration. Documentation must describe the possible plan change when an operator chooses a pin. No breaking migration is introduced.
- **CDR-006**: This replay performs no branch switch, commit, push, remote message, Terraform apply or live infrastructure operation. Record historical test results as historical; do not claim fresh validation or pre-implementation command execution.

### Key Entities

- **Chart selection**: The existing chart and repository plus an optional exact version; omission/null retains the previous selection behavior.
- **Existing release**: The installed chart version, release identity, values, resource address and provider binding used to assess compatibility.
- **Usage evidence**: The pinned Podinfo example and current input documentation that show consumers how to opt in.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: All defined existing-caller comparison cases show zero release changes for both omission and explicit null, with 100% agreement on identity, configuration and bindings.
- **SC-002**: All three supported source-selection cases preserve the caller's exact requested version and unrelated settings; all defined invalid-input categories are rejected with an actionable explanation.
- **SC-003**: One pinned example and one legacy example describe the two adoption paths consistently; the pinned example requires zero undocumented configuration steps.
- **SC-004**: Every stated requirement maps to an acceptance scenario or explicit review check, and every reported validation result identifies whether it is historical or newly executed, including coverage gaps.

## Assumptions & Dependencies

- The historical decisions in `../prior-chart-spec` and the user's explicit scope authorize the flat input and existing defaults. No unresolved product decision requires clarification.
- Callers continue to supply provider configuration, repository access and an existing namespace as required by their current usage. Pinning does not provision these prerequisites.
- Provider/source support determines whether a published exact version can be retrieved. No registry availability or deployment success claim is made by this specification replay.
- Historical evidence reports Terraform 1.15.4 and Helm 2.17.0 / 3.1.1. These are tested combinations reported by the prior package, not a new compatibility floor or a claim that every version is supported.
- Historical plan-only checks did not prove retrieval from a controlled two-version repository/registry. See [replay evidence](replay-evidence.md) for attribution and limits.

## Implementation continuation — 2026-12-25

The later user instruction authorizes correction of the existing implementation, tests and documentation in this isolated checkout, superseding the earlier artifact-only replay boundary. All functional and compatibility requirements and the historical chronology above remain unchanged.

## Review clarification

Exact chart versions may start with `v` and must reach the Helm provider unchanged. An existing release retains its current version when the pin is removed or set to null for the tested provider versions.
