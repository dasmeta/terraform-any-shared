# Tasks: Service chart version pinning

**Feature**: DMVP-11322 / PR 95 | **Target**: `modules/service` | **Design**: [spec](spec.md), [plan](plan.md), [contract](contracts/chart-version.md)

This is a task-generation replay after the implementation already existed. Tasks below are review and evidence tasks for that existing change, not a claim of earlier execution. Historical reports are attributed in [replay evidence](replay-evidence.md); unchecked tasks do not invalidate those reports. Only artifacts in `specs/024-service-chart-version/` may be edited in this replay. Do not switch branches, commit, push, post messages, apply Terraform, or access live infrastructure. The input is additive; outputs, provider constraints, existing defaults and automation remain unchanged. Explicit pins can change rendered resources. Relevant automation is `.pre-commit-config.yaml` and `.github/workflows/`, for review only.

## Phase 1: Setup

- [X] T001 Review the historical decisions and test reports in `specs/024-service-chart-version/historical/{spec,plan,tasks}.md` against `../prior-chart-spec/` and record any discrepancies in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T002 Identify the existing implementation and its post-implementation replay chronology from `modules/service/variables.tf`, `modules/service/deploy.tf`, and `specs/024-service-chart-version/replay-evidence.md`; record provenance without implying prior execution.

## Phase 2: Foundational

- [X] T003 Review `specs/024-service-chart-version/contracts/chart-version.md` and `specs/024-service-chart-version/data-model.md` against `modules/service/variables.tf` and `modules/service/deploy.tf`: `chart_version` is a "nullable string / null", omission and explicit null retain provider selection, and an exact pin is forwarded unchanged; record discrepancies in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T004 Review `specs/024-service-chart-version/quickstart.md` for reproducible, non-live validation steps and distinguish historical reports from future checks in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 3: User Story 1 — Upgrade without changing an existing release (P1, MVP)

**Goal**: Preserve v4.4.1 behavior for omitted and null chart versions.

**Independent test**: Under identical Terraform/provider versions, caller inputs and synthetic state, compare baseline, omitted and explicit-null plans for default singleton and custom keyed/aliased releases. Require each baseline and candidate to be a no-op, with matching source, identity, serialized values, addresses and provider bindings, and unchanged fixture checksums.

- [X] T005 [P] [US1] Review the existing null default and Helm release wiring in `modules/service/variables.tf` and `modules/service/deploy.tf` for unchanged chart source, identity, values and resource address for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T006 [P] [US1] Review the historical synthetic parity procedure and reported Helm 2.17.0 and 3.1.1 results in `specs/024-service-chart-version/historical/plan.md`; identify whether raw plans, provider metadata and fixture checksums are available for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T007 [US1] Reconcile the default and custom, singleton and keyed/aliased parity cases with `specs/024-service-chart-version/quickstart.md`; leave any missing raw evidence unverified rather than inventing results in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 4: User Story 2 — Select an exact chart version (P2)

**Goal**: Forward one exact version for the existing default, HTTPS or OCI chart source and reject invalid pins.

**Independent test**: Inspect plan-only tests for exact default, HTTPS and OCI pins, prerelease/build suffixes and invalid categories; distinguish forwarding from actual chart retrieval. Validate any untested cases only through the offline procedures in the quickstart and report actual outcomes.

- [X] T008 [P] [US2] Review `modules/service/variables.tf` and `specs/024-service-chart-version/contracts/chart-version.md` for complete three-component versions, supported prerelease/build suffixes, and rejection of empty, whitespace-only, padded, partial, wildcard, range and floating values for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T009 [P] [US2] Review default, HTTPS and OCI forwarding assertions and invalid-input diagnostics in `modules/service/tests/chart_version.tftest.hcl` against `specs/024-service-chart-version/spec.md` for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T010 [US2] Reconcile historical plan-only forwarding reports with `specs/024-service-chart-version/research.md` and explicitly retain the lack of controlled two-version chart retrieval evidence in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 5: User Story 3 — Adopt pinning from documented usage (P3)

**Goal**: Make the optional pin usable through a Podinfo example and accurate upgrade guidance.

**Independent test**: Compare the pinned Podinfo example, legacy omission example, module input reference and changelog; confirm prerequisites, `6.9.1`, null/omitted behavior and the possibility of a plan change for a different pin.

- [X] T011 [P] [US3] Review `modules/service/examples/pinned-chart/{0-setup.tf,1-example.tf,README.md}` for Podinfo `6.9.1`, provider setup and existing namespace prerequisites, and compare the omission path in `modules/service/examples/basic/` for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T012 [P] [US3] Review `modules/service/README.md` and `CHANGELOG.md` for the optional flat input, chart versus module version, provider-selected omission/null behavior and plan review when pinning the installed version for reconciliation in `specs/024-service-chart-version/replay-evidence.md`.
- [X] T013 [US3] Compare historical example validation and generated-docs reports with `specs/024-service-chart-version/quickstart.md`; label them historical and record any unverified prerequisites or documentation drift in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 6: Polish and cross-cutting concerns

- [X] T014 Verify requirement-to-evidence coverage and remaining gaps for FR-001, FR-002, FR-006, FR-007 and CDR-003–004 in `specs/024-service-chart-version/contracts/chart-version.md` and `specs/024-service-chart-version/replay-evidence.md`.
- [X] T015 Review `specs/024-service-chart-version/tasks.md` against `specs/024-service-chart-version/spec.md` and `plan.md` for chart-version-only scope, prohibited operations and truthful chronology; record any unresolved discrepancy in `specs/024-service-chart-version/replay-evidence.md`.

## Dependencies & execution order

Setup T001–T002 → foundational T003–T004 → US1, US2 and US3 → polish T014–T015. Stories are independently reviewable after foundation; US3 describes the contract reviewed in US1 and US2. Within US1, T005 and T006 precede T007; within US2, T008 and T009 precede T010; within US3, T011 and T012 precede T013. Tasks marked [P] inspect separate source files; their shared evidence-file updates must be serialized or reconciled to avoid conflicts.

### Parallel examples

- US1: T005 reviews implementation while T006 reviews historical parity reports.
- US2: T008 reviews validation grammar while T009 reviews test coverage.
- US3: T011 reviews examples while T012 reviews consumer documentation.

## Implementation strategy

Start with US1 as the MVP compatibility review, then independently review exact pins (US2) and adoption guidance (US3). Complete cross-cutting evidence reconciliation last. The existing implementation and historical reports are inputs; new runtime checks, if separately undertaken, must report actual results and remain offline and non-destructive. This task list does not authorize module edits or live operations.
