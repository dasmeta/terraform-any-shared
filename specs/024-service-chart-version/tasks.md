# Tasks: Service chart version pinning

**Input**: `spec.md`, `plan.md`, `data-model.md`, `contracts/chart-version.md`, `quickstart.md`.
**Chronology**: Generated after the existing implementation and prior review replay; checked items mean the existing work was inspected or newly completed, not that it occurred in this order. Historical task markers remain in `historical/tasks.md` and prior replay evidence remains in `replay-evidence.md`. Verification not independently reproduced remains unchecked.

## Phase 1: Setup

- [x] T001 Identify the existing feature scope, baseline and permitted changes in `specs/024-service-chart-version/spec.md` and `specs/024-service-chart-version/plan.md`.
- [x] T002 Preserve prior implementation and workflow chronology in `specs/024-service-chart-version/replay-evidence.md` and `specs/024-service-chart-version/historical/tasks.md`.

## Phase 2: Foundational

- [x] T003 Establish the null/default and exact-version contract in `specs/024-service-chart-version/contracts/chart-version.md` without changing provider floors.
- [x] T004 Identify the existing release identity, source, values and provider binding invariants in `modules/service/deploy.tf` and `specs/024-service-chart-version/quickstart.md`.

## Phase 3: User Story 1 — Upgrade without changing an existing release (P1)

**Goal**: Preserve existing provider selection for omitted or null input.
**Independent test**: Compare v4.4.1, omitted and null synthetic existing-release plans for default singleton and custom keyed/aliased calls, with identical providers, no-op plans, matching metadata and unchanged fixtures.

- [x] T005 [US1] Define the optional nullable `chart_version` input with null default in `modules/service/variables.tf`.
- [x] T006 [US1] Forward the input to the existing release without changing identity, source or values in `modules/service/deploy.tf`.
- [x] T007 [US1] Independently reproduce the baseline, omission and null synthetic parity matrix and fixture checksums described in `specs/024-service-chart-version/quickstart.md` and record results in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 4: User Story 2 — Select an exact chart version (P2)

**Goal**: Forward an exact pin unchanged and reject invalid selections.
**Independent test**: Plan default, HTTPS and OCI pins including suffixes and assert failures for each invalid input category.

- [x] T008 [US2] Add plan-only default, HTTPS and OCI forwarding assertions and invalid input tests in `modules/service/tests/chart_version.tftest.hcl`.
- [x] T009 [US2] Add explicit whitespace-only and wildcard rejection cases in `modules/service/tests/chart_version.tftest.hcl`.
- [x] T010 [US2] Implement anchored exact-version validation and actionable diagnostic in `modules/service/variables.tf`.
- [x] T011 [US2] Execute the plan-only tests with available isolated Helm provider versions and record versions, results and limitations in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 5: User Story 3 — Adopt pinning from documented usage (P3)

**Goal**: Explain pinning and provide a usable Podinfo example.
**Independent test**: Validate the example and compare its pin and prerequisites with the input reference and legacy example.

- [x] T012 [P] [US3] Provide the pinned Podinfo 6.9.1 usage and prerequisites in `modules/service/examples/pinned-chart/1-example.tf` and `modules/service/examples/pinned-chart/README.md`.
- [x] T013 [P] [US3] Document null selection, chart versus module version and upgrade plan review in `modules/service/README.md` and preserve the omission example in `modules/service/examples/basic/main.tf`.
- [x] T014 [US3] Record the additive input in `CHANGELOG.md`.
- [x] T015 [US3] Validate `modules/service/examples/pinned-chart/` and generated `modules/service/README.md`, recording actual outcomes in `specs/024-service-chart-version/replay-evidence.md`.

## Phase 6: Polish & Cross-Cutting Concerns

- [x] T016 Run formatting and appropriate offline validation for `modules/service/` and record actual results in `specs/024-service-chart-version/replay-evidence.md`.
- [x] T017 Reconcile validation instructions and evidence limits in `specs/024-service-chart-version/quickstart.md` and `specs/024-service-chart-version/contracts/chart-version.md`.
- [x] T018 Check task format, scope and whitespace in `specs/024-service-chart-version/tasks.md` and the changed files.

## Dependencies & Execution Order

Setup → foundation → US1 → US2 → US3 → polish. US2 depends on the shared input and forwarding from US1; US3 documents that contract. The synthetic parity task T007 can be verified independently of US2 and US3 once a safe fixture is available. Tests are listed before implementation in US2, but the implementation predates this task generation.

## Parallel Examples

- US1: compare the baseline source in `modules/service/deploy.tf` while preparing the separate synthetic fixture in `specs/024-service-chart-version/quickstart.md`.
- US2: review the input validation in `modules/service/variables.tf` while examining existing assertions in `modules/service/tests/chart_version.tftest.hcl`.
- US3: T012 and T013 touch separate files and can proceed in parallel; T014 follows their contract review.

## Implementation Strategy

MVP is US1 compatibility. Add US2 exact pinning and validation, then US3 consumer guidance. Existing implementation is retained and inspected; only missing requirements are corrected. Do not claim historical tests as new runs or use live cluster operations.

## Review follow-up

- [x] T019 Accept an optional `v` prefix in the exact chart version, verify it passes through unchanged, and document pin removal behavior.
