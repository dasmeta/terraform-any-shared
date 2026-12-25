# Tasks: Optional chart version for service

- [x] T001 Implement the approved optional top-level chart_version and forward it to the existing release. Preserve the published inputs, defaults and Terraform address. Covers FR-001, FR-002, FR-006 and FR-007.
- [x] T002 Add the pinned Podinfo example, document omitted and null behavior in the module README, and add the unreleased changelog entry.
- [x] T003 Add plan-only module tests for exact chart versions and invalid pins. Cover the default chart, HTTPS, and OCI wiring.
- [x] T004 Compare real-provider plans for published v4.4.1, the candidate with omission, and the candidate with explicit null using the same read-only synthetic state. Verify zero release actions and unchanged provider and resource addresses.
- [x] T005 Check formatting, generated docs, example validation, and module tests. Record exact versions, evidence, and coverage gaps.
