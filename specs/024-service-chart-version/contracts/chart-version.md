# Contract: Optional service chart version

**Applies to**: `modules/service`, DMVP-11322 / PR 95.
**Baseline**: v4.4.1 (`9253eec60e9f03af6bf918197aa16a553caf38ac`).
**Status**: Design contract for the existing implementation; planning replay after implementation.

## Consumer input

`chart_version` is an optional flat Terraform string with default null. Omission and explicit null leave chart-version selection to the provider. An exact non-null pin is forwarded unchanged to `helm_release.service.version`.

The existing `chart`, `repository`, `name`, `namespace` and `helm_values` inputs retain their defaults, requiredness and serialization. Default selection remains `base` from `https://dasmeta.github.io/helm/`. No grouped configuration, extra values surface, output or provider floor is added.

## Validation

The implemented exact-version grammar is:

```text
core       = number "." number "." number
number     = "0" or a nonzero digit followed by zero or more digits
identifier = one or more ASCII letters, digits or "-"
suffix     = identifier ("." identifier)*
version    = core ["-" suffix] ["+" suffix]
```

The entire string must match. An optional leading `v` is accepted and passed unchanged. Whitespace trimming, wildcard expansion, constraint solving and floating aliases are not supported. This is the current exact-version syntax, not a promise of full strict SemVer validation. Publication and provider-specific resolution of a syntactically accepted pin remain source/provider responsibilities.

| Input | Expected result |
| --- | --- |
| Omitted / null | Existing provider selection; same compatibility outcome as baseline. |
| `1.2.3`, `6.9.1` | Accept and forward unchanged. |
| `1.2.3-rc.1+build.2` | Accept syntax and forward unchanged; source/provider must support it. |
| Empty, spaces only, ` 1.2.3 ` | Reject. |
| `1.2`, `1.2.x`, `>= 1.2.3`, `latest` | Reject. |

Current diagnostic: “Specify an exact chart version such as 1.2.3, or leave chart_version unset.”

## Compatibility invariant

For each matrix provider, use the same exact Terraform/provider versions, lock file, caller inputs, synthetic installed-release state, module call paths/keys and provider bindings. Compare the baseline, candidate omitted and candidate null. Require all three to be no-ops and to match resource address, provider binding, identity, chart source, serialized values and computed version. Require unchanged fixture checksums.

Cover default singleton and custom keyed/aliased calls. Compare actual plan JSON and state/provider metadata. Mocked computed values do not establish this invariant.

An explicit pin may request a chart upgrade. The omitted/null guarantee must not be generalized to every explicit pin or to every provider version.

## Requirement-to-evidence map

| Requirement | Acceptance check | Historical/current evidence and limitation |
| --- | --- | --- |
| FR-001 | AC-01 parity; AC-02 pin source/identity/value checks | Historical real-provider comparisons plus existing mock HTTPS assertions; raw plans absent. |
| FR-002 | Null/omitted parity, exact default/HTTPS/OCI pins, invalid categories and supported suffix | Eight reported tests per provider. Whitespace-only/wildcard lack separate runs; retrieval not proven. |
| FR-006 | Stable release and provider addresses with baseline and both candidates no-op | Two no-op releases per variant reported for Helm 2.17.0 and 3.1.1. |
| FR-007 | Flat input, Podinfo example, README and Unreleased entry | Present in source; example validation and docs checks reported historically. |
| CDR-003 / SC-001 | Full before/after comparison procedure | Preserved in [plan](../plan.md) and [quickstart](../quickstart.md); not rerun. |
| CDR-004 / SC-002 | Forwarding separate from controlled two-version retrieval | Retrieval remains unverified; no fallback or registry feature added. |
| SC-003 / SC-004 | Consistent usage and attributed evidence | Consumer docs remain the usage reference; [replay evidence](../replay-evidence.md) records chronology and limits. |

## Delivery boundary

No state migration is designed. Consumer documentation must distinguish chart pin from Terraform registry module `version` and advise plan review when choosing the installed version. Existing callers need no mandatory input change. This replay generates design artifacts only; it performs no apply, live infrastructure access or release.

## Implementation continuation — 2026-12-25

The checked-in mock suite now separately tests whitespace-only and wildcard rejection. Newly executed results and remaining parity and retrieval limitations are recorded in [replay evidence](../replay-evidence.md); the historical evidence table above retains its original attribution.
