# Implementation Plan: Service chart version pinning

**Branch**: `dmvp-11322-service-helm-contract` (existing; unchanged) | **Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)
**Tracking**: DMVP-11322 / PR 95
**Input**: `specs/024-service-chart-version/spec.md`; historical inputs from `../prior-chart-spec`, preserved in [historical/](historical/).

**Status**: Planning replay completed after implementation. HEAD already contains the module change at `b48f0d34c8dac57bc7cd0a6d7022d29f90cd0664`. These workflow commands did not precede implementation. Reported historical tests are not newly executed tests. [Replay evidence](replay-evidence.md) records chronology and limits.

## Summary

Retain the existing service Helm wrapper and its single optional flat `chart_version` string, default null, forwarded to `helm_release.service.version`. Omission and explicit null must match published v4.4.1 under identical existing-release comparison conditions. Exact pins must pass through unchanged; invalid pins must fail variable validation. Preserve the pinned Podinfo example, legacy omission example, module documentation and Unreleased entry.

This replay edits only this feature package. Module code, examples, tests, consumer docs, repository automation and remote records are context, not edit targets. No grouped input migration, new output, version floor change, value restructuring or deployment control is included.

## Technical Context

**Terraform/OpenTofu Version**: The service module declares no Terraform version constraint. Do not infer a `~> 1.3` floor from repository-wide summaries or add one. Historical runner: Terraform 1.15.4; OpenTofu was not reported tested.
**Providers / Upstream Modules**: Existing `hashicorp/helm` resource wrapper, with no module-level provider version constraint. Historical matrix: Helm 2.17.0 and 3.1.1. The pinned example selects `~> 3.0`; that is an example choice, not the module's support boundary.
**Target Module Path**: `modules/service`.
**Examples / Tests in Scope**: `examples/pinned-chart/{0-setup.tf,1-example.tf,README.md}`, unchanged `examples/basic/`, `tests/chart_version.tftest.hcl`, and the historical synthetic existing-release parity design.
**Automation Gates**: Terraform format, initialization/validation, plan-only tests, generated-docs comparison, and real-provider parity comparison. Existing pre-commit, tflint, checkov, tfsec and release workflows are preserved. CI's permissive test step is not proof of success.
**Target Platform**: Helm-managed Kubernetes releases. This replay accesses no cluster or live infrastructure.
**Constraints**: One approved optional flat input; unchanged defaults, identity, addresses, provider bindings and serialized values; all replay artifacts under this package.
**Scale/Scope**: One existing module. No new module, related submodule or automation change. No raw historical plans or state fixtures were supplied.

## Constitution Check

The initial gate was evaluated from the active spec, constitution, source and historical plan before Phase 0 research. The same gate was re-evaluated against the Phase 1 artifacts.

| Gate | Before research | After design | Basis |
| --- | --- | --- | --- |
| Coherent responsibility and repository scope | Pass | Pass | One Helm wrapper; only feature artifacts edited. |
| Opinionated interface | Pass with approved exception | Pass with approved exception | Only flat `chart_version`; explicit user instruction and historical approval override grouped-component guidance for this slice. |
| Docs, examples and tests aligned | Pass for design | Pass for design | File coverage and acceptance checks below include all three; test evidence gaps remain explicit. |
| Versions/providers reviewed | Pass with preserved baseline gap | Pass with preserved baseline gap | No service `versions.tf`, `version.tf` or `providers.tf` exists. Preserve its unspecified constraints; do not claim universal support from two tested versions. |
| Breaking changes/default weakening/conflicts surfaced | Pass | Pass | No broader interface or migration proposed. Existing flat-input exception retained; no new approval required. |
| Verification and workflow provenance | Pass for replay | Pass for replay | Historical evidence retained; runtime checks not rerun; no claim of pre-implementation compliance or merge-gate execution. |

The constitution's suggested `2-assert.tf` example-test layout is intentionally replaced by the already-existing independent native `tests/*.tftest.hcl` layout. Examples remain consumer documentation. This is a documented deviation from a SHOULD, consistent with the required module skill.

These design gates do not certify that the original change followed Speckit before implementation, that remote CI passed, or that every acceptance case has fresh runtime evidence.

## Project Structure

### Documentation (this feature)

```text
specs/024-service-chart-version/
├── spec.md                       # existing specify/clarify replay
├── plan.md                       # this planning replay
├── research.md                   # Phase 0 decisions and evidence
├── data-model.md                 # Phase 1 entities and invariants
├── contracts/chart-version.md    # consumer and compatibility contract
├── quickstart.md                 # validation guide, not an execution report
├── replay-evidence.md            # additive command/provenance record
├── historical/
│   ├── spec.md                   # exact historical input copies
│   ├── plan.md
│   └── tasks.md
├── checklists/requirements.md     # existing specification checklist
└── tasks.md                      # historical markers; not regenerated
```

### Source Code (repository root; inspected, not edited)

```text
modules/service/
├── deploy.tf
├── variables.tf
├── README.md
├── examples/
│   ├── basic/                    # legacy omission example
│   └── pinned-chart/
│       ├── 0-setup.tf
│       ├── 1-example.tf
│       └── README.md
└── tests/chart_version.tftest.hcl
CHANGELOG.md
.pre-commit-config.yaml
.github/workflows/
```

**Structure Decision**: Preserve `deploy.tf` and the current module layout. No new provider file, output, local, state mapping or scaffold is needed. The wrapper already manages `helm_release.service`; provider-maintained cloud module searches and scratch-template fallback are not applicable to this existing chart-wrapper extension.

## Design and file coverage

| Existing file | Approved feature behavior / review obligation |
| --- | --- |
| `modules/service/variables.tf` | Nullable string with null default; validate complete exact numeric versions and supported suffixes; reject blank/padded/partial/wildcard/range/floating values. No trimming or fallback. |
| `modules/service/deploy.tf` | Forward `var.chart_version` to the existing release version argument. Preserve every other argument and the single `yamlencode(helm_values)` document. |
| `modules/service/tests/chart_version.tftest.hcl` | Plan-only mock tests for default/HTTPS/OCI wiring and invalid pins. Separate real-provider fixtures establish omitted/null parity. |
| `modules/service/examples/pinned-chart/` | Podinfo 6.9.1, HTTPS source, two replicas, local module source, provider prerequisite and existing namespace. |
| `modules/service/examples/basic/` | Retain omission usage; no layout migration in this replay. |
| `modules/service/README.md` | Current input reference, example links, chart version versus registry module version, omission/null behavior and pin-adoption plan review. |
| `CHANGELOG.md` | Existing Unreleased / Added entry for optional `chart_version`, linked to PR 95 and DMVP-11322. Additive feature corresponds to a minor release; this replay makes no release. |

No output, existing input requiredness, default chart/repository, provider configuration or release address changes. Only an explicit pin may change the requested chart and rendered resources. Existing omitted/null callers require no migration; no upgrade guide or moved block is required by this design.

The modern-capability decision is retained from historical planning: use the existing Helm version argument, reported supported by both tested provider majors. This replay introduces no new capability and makes no new minimum-provider or deprecation certification.

## Before-and-after Helm parity design

“Before” means the published v4.4.1 source at `9253eec60e9f03af6bf918197aa16a553caf38ac`; “after” means the implemented candidate. It does not mean this replay ran tests before implementation.

1. Use a disposable local backend with synthetic existing-release state containing known installed chart versions. Never use production state or credentials.
2. For each exact provider version, hold Terraform version, lock file, release inputs, root module call names, instance keys and provider configuration/aliases constant.
3. Compare three variants: v4.4.1 with no new argument, candidate with omission, and candidate with explicit null. Change only the module source and input under test.
4. Cover the singleton default `base` chart and a custom chart in a keyed call with an aliased Helm provider.
5. Run real-provider plans with refresh disabled. Keep state fixtures read-only and compare their checksums before and after all plans. If provider initialization requires Kubernetes access, use only an isolated synthetic endpoint; an unavailable fixture is an unverified case.
6. Require the baseline itself to show no changes before interpreting either candidate. Inspect each release's plan-JSON actions for `["no-op"]`, not only the plan summary.
7. Independently compare resource addresses, provider bindings, name, namespace, chart, repository, serialized values and provider-computed version across all three variants.
8. Record exact tool selections, exit codes, plan JSON and fixture checksums. A mock-computed version cannot substitute for this comparison.

## Exact-pin and documentation validation design

| Scenario | Required observation |
| --- | --- |
| Default chart, HTTPS, OCI | Exact requested pin forwarded without changing source, identity or values. |
| Supported prerelease/build suffix | Complete version such as `1.2.3-rc.1+build.2` reaches the provider unchanged. This is not a claim of full strict SemVer validation. |
| Invalid pins | Empty, whitespace-only, padded, range, partial, wildcard and `latest` values fail with the exact-version diagnostic. |
| Controlled source resolution | Retain the original design of isolated HTTPS and OCI sources, each containing two synthetic versions; prove which artifact resolves. This remains unperformed historical coverage, not a new feature or a completed test. |
| Example and docs | Initialize with backend disabled, validate Podinfo example, check formatting and generated README inputs, and review omitted/null and chart-versus-module-version wording. |

See [quickstart.md](quickstart.md) for commands and fixture prerequisites; see [contracts/chart-version.md](contracts/chart-version.md) for the acceptance mapping. No Terraform command is executed by this planning replay.

## Historical verification results and limits

Source: [unchanged historical plan](historical/plan.md), “Verification results”. These are reported completed checks, not fresh runs.

| Reported Terraform | Helm provider | v4.4.1 | Candidate omitted | Candidate null | Plan-only module tests |
| --- | --- | --- | --- | --- | --- |
| 1.15.4 | 2.17.0 | 2 no-op releases | 2 no-op releases | 2 no-op releases | 8 passed |
| 1.15.4 | 3.1.1 | 2 no-op releases | 2 no-op releases | 2 no-op releases | 8 passed |

The prior report states unchanged fixture checksums, matching release values/addresses/provider bindings, real-provider HTTPS/OCI Podinfo 6.9.1 forwarding, example validation with Helm 3.1.1, and passing formatting, generated-docs and whitespace checks without a live cluster.

The supplied historical package contains only three Markdown files. Raw plan JSON, fixture state, checksums and command logs were not supplied. Controlled two-version chart retrieval was explicitly not performed. Current tests have eight runs; whitespace-only and wildcard cases lack separate reported runs. The two-provider matrix proves no claim about every Terraform/Helm version. These remain review-visible evidence limits.

## Standards and delivery context

Shared guidance came from the installed `terraform-module-developer` skill's constitution references; repository-specific authority is `.specify/memory/constitution.md`. No shared policy is rewritten here. The feature package has spec/plan/tasks coverage for `modules/service`, but the module-change gate and original workflow chronology are not certified by this replay.

| Baseline axis | Observed state / bounded gap |
| --- | --- |
| Docs | Module README, generated table, example links and Unreleased entry exist. No consumer migration is designed. |
| Examples | Pinned example uses numbered setup/usage files. Legacy basic example uses `provider.tf`/`main.tf`; preserve it as requested. |
| Tests | Native test file exists independently of examples, with eight plan runs and assertions/expected failures. Real parity fixture inputs are absent from the supplied evidence. |
| Pre-commit | Formatting/docs hooks exist. Standard release-policy scripts and hooks are absent; no adoption work is included. |
| CI validation | Service appears in test/lint/security matrices; reusable actions use `@main` and permissive failure handling. Service runner version is not explicitly pinned in the local test job. Require explicit successful validation results; do not infer them from CI configuration. |
| Release | Release workflow and changelog exist. Release automation and remote PR state were not audited or changed; accountable release maintainer remains unconfirmed from historical planning. |

CloudBrowser context is conditional reusable-catalog work with no resolved customer or authorized catalog update. Only local source and historical evidence are compared. Catalog relations, ownership and remote ticket status are outside this replay.

## Complexity Tracking

| Exception / gap | Why retained | Alternative rejected |
| --- | --- | --- |
| Flat component input | User explicitly requires the approved flat `chart_version` alongside `chart` and `repository`. | Grouped migration widens scope and introduces compatibility work. |
| Existing unspecified module version constraints | Preserve published consumer contract; historical tested versions are recorded separately. | Adding floors or provider-major restrictions changes that contract. |
| Native tests separate from examples | Existing implementation and module skill use independent `.tftest.hcl` tests. | New `2-assert.tf` example assertions would duplicate verification and change scope. |
| Incomplete historical raw evidence and permissive CI | Record exactly what is reported and what remains unverified. | Treating a green job or mock version as real parity proof is insufficient. |

## Phase completion and handoff

Phase 0 produced [research.md](research.md). Phase 1 produced [data-model.md](data-model.md), [contract](contracts/chart-version.md) and [quickstart.md](quickstart.md). No unresolved product clarification or unjustified new design violation remains. Disabled before/after plan hooks are recorded in [replay-evidence.md](replay-evidence.md).

Next command: `$speckit-tasks` to reconcile the existing historical task list within the same package. This command stops after Phase 1; it neither regenerates task completion claims nor implements changes.

## Implementation continuation — 2026-12-25

The user subsequently authorized implementation and corrections within the isolated clone, superseding this planning replay's artifact-only edit boundary. The existing implementation predates this continuation; the historical plan and replay chronology remain unchanged. Regenerate actionable implementation and verification tasks, retain the approved narrow interface, add missing validation coverage and reconcile documentation. No provider floor, feature expansion, branch or remote operation is authorized.
