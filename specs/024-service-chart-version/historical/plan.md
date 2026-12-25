# Implementation plan: Optional Helm chart version for service

**Branch** `dmvp-11322-service-helm-contract`

**Status** Implemented and locally verified

**Tracking** [DMVP-11322](https://tutorbot.atlassian.net/browse/DMVP-11322)

**Requirements** [Spec](spec.md), FR-001, FR-002, FR-006, FR-007 and acceptance checks AC-01 and AC-02

## Scope

Add chart-version pinning to `modules/service` in `dasmeta/terraform-any-shared`. The baseline is published v4.4.1 at `9253eec60e9f03af6bf918197aa16a553caf38ac`.

## Implementation

1. Add a top-level `chart_version` string with `default = null` in `modules/service/variables.tf`. The requester approved this shape as a scoped exception to grouped component inputs because `chart` and `repository` are already top-level. Treat omission and explicit `null` identically. Validate a non-null string as one exact chart version, including supported prerelease and build syntax. Reject blanks, surrounding whitespace, ranges, and aliases such as `latest`. Use existing Terraform variable validation and verify its compatibility on the supported Terraform versions.
2. In `modules/service/deploy.tf`, set `version = var.chart_version` on the existing `helm_release.service`. Terraform treats a null resource argument as omitted. Let the provider continue its existing version selection in that case. Preserve resource name, provider binding, release name, namespace, chart and repository resolution, default `base` chart and repository, and the single YAML document for `helm_values`. No address mapping is expected. [Terraform null semantics](https://developer.hashicorp.com/terraform/language/expressions/types), [Helm provider release reference](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release)
3. Keep provider and Terraform requirements as they are. Identify the actual consumer and test provider selections from the available locks and examples before choosing the test matrix. Test each provider major claimed as supported using the same exact Terraform and provider versions on both sides of every comparison. The module currently specifies neither a Terraform version nor a Helm provider version. A stronger tooling requirement for mock tests belongs in the test runner, separate from the module contract.
4. Add plan-only coverage, documentation, an example and the unreleased changelog entry listed below. Review the results before a release proposal. The accountable maintainer remains to be confirmed.

## Verification

Use synthetic inputs, local module sources, and a disposable test directory with a local backend. Keep baseline and candidate fixtures identical except for the module source and the input under test. Use the same root module call name and instance keys in both configurations. Use a lock file per provider version. A source switch in the test harness keeps the call address stable.

| Check | Procedure | Pass condition |
| --- | --- | --- |
| Baseline versus omitted pin | Plan the published module and candidate with the same caller against a read-only synthetic existing-release state with a known installed chart version. Run with refresh disabled. Cover the default chart and a custom repository/chart, including a singleton and keyed module call. | Both plans show a no-op for the tracked Helm release. Addresses, provider binding, name, namespace, chart, repository and serialized values match. The fixture checksum is unchanged. |
| Explicit null | Repeat the candidate plan with `chart_version = null`. Compare it with omitted and baseline plans. | Same no-op and address as the baseline. If provider-computed `version` appears in the plan, confirm it matches the baseline outcome. |
| Exact pin | Run plan-only module fixtures for the default `base` chart with only the pin set, a named chart with an HTTPS repository and a named chart with an OCI repository. Assert the version and other provider inputs. For an HTTPS and OCI fixture, verify provider source/version resolution with two synthetic versions in an isolated repository or registry. | The requested chart version reaches the provider and resolves to the intended fixture version. The chart source, release identity and serialized values match the caller's inputs. |
| Invalid pin | Exercise blank or whitespace-padded strings, a range, a partial version or wildcard, and `latest`. Include exact prerelease and build syntax as accepted cases where the provider supports them. | Invalid strings fail input validation with a useful diagnostic. Valid supported versions pass through unchanged. |
| User-facing example | Format the module and example, initialize with the backend disabled, validate the example against the candidate module, run the plan-only tests, and check the generated README input table. | The example and docs match the implemented interface. Test failures are visible in review evidence. |

Use the plan-only pattern in `modules/gitlab-runner/tests/chart_version.tftest.hcl` for input wiring. Mocked computed values can make an omitted version look set, so use the real provider and read-only fixture for the compatibility comparison. Inspect per-resource actions in plan JSON and independently compare the address and provider binding. Require the baseline itself to show a no-op before treating a candidate no-op as proof. If the real provider requires Kubernetes access even with refresh disabled, use an isolated synthetic fixture endpoint. Record any unverified provider scenario as a compatibility gap for review.

The repository's reusable Terraform test step is configured with `continue-on-error: true`. Record explicit, successful exit codes for local or required checks in review evidence. The plan relies on `terraform fmt -check`, `terraform validate`, `terraform test`, the baseline comparison, and the generated docs check. Use only plan operations with synthetic fixtures. Applying Terraform, changing tracked state, performing live Helm operations and publishing a release are outside this plan.

## Example and documentation

Add `modules/service/examples/pinned-chart/` with a local module source and a short README. Use Podinfo to show a caller choosing another chart and pinning it. Document the Helm provider configuration prerequisite and use an existing namespace. Retain `examples/basic` as the legacy example that omits the pin. The following call is the sample to validate against the candidate module. [Podinfo chart 6.9.1](https://artifacthub.io/packages/helm/podinfo/podinfo/6.9.1)

```hcl
module "podinfo" {
  source = "../.."

  name          = "podinfo"
  namespace     = "default"
  repository    = "https://stefanprodan.github.io/podinfo"
  chart         = "podinfo"
  chart_version = "6.9.1"

  helm_values = {
    replicaCount = 2
  }
}
```

Update `modules/service/README.md` to link the example and document the new input in the generated table. Describe the difference between top-level `chart_version` for the chart and Terraform's registry module `version` argument. Explain that omitted or null `chart_version` leaves provider selection in place. For an existing release, explain that adopting a pin can change the plan and that the operator should choose the installed chart version when seeking parity. The test asserts stable behavior for omitted and null pins.

Add a root `CHANGELOG.md` entry under **Unreleased / Added** following the module development release-documentation standard. Proposed entry wording is “`modules/service` adds optional `chart_version` to pin the selected Helm chart.” Include the ticket and eventual pull request link. An upgrade guide is unnecessary if the compatibility checks pass and existing callers need no action.

## Planned files and readiness

| File or directory | Purpose |
| --- | --- |
| `modules/service/variables.tf` | Declare and validate the optional input. |
| `modules/service/deploy.tf` | Pass it through to `helm_release.version`. |
| `modules/service/tests/chart_version.tftest.hcl` and synthetic fixtures | Verify pinning, validation, provider argument shape and legacy plan parity. |
| `modules/service/examples/pinned-chart/` | Show an alternate HTTPS chart with an explicit version. |
| `modules/service/README.md` and root `CHANGELOG.md` | Describe consumer usage, default behavior and the additive change. |

The change stays within the existing Helm wrapper. The approved input is additive, and the proposed compatibility matrix and read-only comparison are mandatory before claiming parity. Record the actual provider matrix and complete the Spec Kit tasks and compatibility review before module edits. This plan covers the chart-version slice only.

The Helm provider version field is a supported capability. Adding this input requires no provider or Terraform floor change. Implementation was authorized for this slice, including the scoped top-level input exception. Execution is tracked in [tasks.md](tasks.md).

## Verification results

Terraform 1.15.4 produced the following results with the signed HashiCorp Helm providers. The v4.4.1 source was extracted directly from its Git tag. For each provider version, all three plans used the same read-only state fixture, release inputs and module call paths. The fixture checksum matched before and after. The singleton used the default DasMeta chart. The keyed call used Podinfo and an aliased Helm provider.

| Helm provider | v4.4.1 | Candidate omitted | Candidate explicit null | Plan-only module tests |
| --- | --- | --- | --- | --- |
| 2.17.0 | 2 no-op releases | 2 no-op releases | 2 no-op releases | 8 passed |
| 3.1.1 | 2 no-op releases | 2 no-op releases | 2 no-op releases | 8 passed |

The plan JSON matched release values, addresses and provider bindings for omission and explicit null. Fresh real-provider plans also reported Podinfo version 6.9.1 with both the public HTTPS and OCI chart sources. Those plans checked version forwarding through the real provider and did not use a controlled two-version registry to prove chart retrieval. The Podinfo example validated with Helm 3.1.1. Terraform formatting, generated docs and whitespace checks passed. All verification used plan-only operations without a live Kubernetes cluster.
