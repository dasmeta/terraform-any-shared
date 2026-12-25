# Quickstart: Validate service chart-version behavior

This is a validation guide, not a log of executed commands. The planning replay ran no Terraform commands. Historical results are in [plan.md](plan.md) and the exact [historical plan](historical/plan.md); coverage limits are in [replay-evidence.md](replay-evidence.md).

## Prerequisites and boundaries

Run from the repository root with Bash, Git, Python 3, jq, terraform-docs and an already available Terraform runner. To reproduce the historical matrix, select Terraform 1.15.4 and exact Helm providers 2.17.0 and 3.1.1. Use trusted provider packages and a configured local mirror/cache if network installation is unavailable. No installation is performed by this guide's preparation steps.

Use only synthetic inputs, disposable local backends and isolated fixture endpoints. Do not use production state, a real kubeconfig, remote backends or live Kubernetes/Helm operations. No apply is part of any scenario. Mock tests need a runner that supports the checked-in `mock_provider` tests; do not change the module's consumer version floor for that purpose.

All generated validation artifacts belong under `specs/024-service-chart-version/.validation/` and must remain uncommitted. Begin in a fresh directory or use a new run directory rather than overwriting prior evidence.

```bash
set -euo pipefail
repo_root="$(git rev-parse --show-toplevel)"
feature_dir="$repo_root/specs/024-service-chart-version"
validation_dir="$feature_dir/.validation"
test ! -e "$validation_dir"
mkdir -p "$validation_dir"
terraform version -json > "$validation_dir/terraform-version.json"
test "$(jq -r .terraform_version "$validation_dir/terraform-version.json")" = "1.15.4"
git -C "$repo_root" rev-parse HEAD 'v4.4.1^{commit}' > "$validation_dir/source-commits.txt"
```

The expected baseline commit is `9253eec60e9f03af6bf918197aa16a553caf38ac`. The implementation present during planning was `b48f0d34c8dac57bc7cd0a6d7022d29f90cd0664`. Record any later source/tool selection as a different run.

## 1. Format, validate and run existing mock tests

Create independent copies of the module under the feature package. Exact provider selection belongs to these disposable runners, not to the module interface.

```bash
for helm_version in 2.17.0 3.1.1; do
  case_dir="$validation_dir/helm-$helm_version"
  mkdir -p "$case_dir"
  cp -R "$repo_root/modules/service" "$case_dir/module"
  cat > "$case_dir/module/test-provider.tf" <<EOF
terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "= $helm_version"
    }
  }
}
EOF
  terraform -chdir="$case_dir/module" fmt -check -recursive
  terraform -chdir="$case_dir/module" init -backend=false -input=false > "$case_dir/init.log" 2>&1
  terraform -chdir="$case_dir/module" validate > "$case_dir/validate.log" 2>&1
  terraform -chdir="$case_dir/module" test -filter=tests/chart_version.tftest.hcl > "$case_dir/test.log" 2>&1
  printf 'init=0\nvalidate=0\ntest=0\n' > "$case_dir/exit-codes.txt"
done
```

With `set -e`, a failure stops before writing the success record; retain the failing log and actual exit code separately. Confirm each lock file selected the requested provider version. Expect **eight discovered, passed plan runs per provider**, not a successful command that discovered zero tests.

The tests cover default, HTTPS and OCI pin forwarding, including `1.2.3-rc.1+build.2`, plus empty/padded/range/partial/latest negatives. They do not prove omitted/null real-provider parity, whitespace-only/wildcard rejection as separate scenarios, or actual chart retrieval. Those gaps must not disappear from the report.

For later complete validation, exercise the missing whitespace-only and wildcard cases with expected failures on `var.chart_version` in an isolated test fixture. Follow the [contract](contracts/chart-version.md). This planning replay does not add or run those tests.

## 2. Validate the pinned Podinfo example and documentation

The copied example's `source = "../.."` still resolves to the copied candidate. Pin the validation runner's example selection to the historical Helm 3.1.1. The example's normal kubeconfig-based setup must not be used for a plan here; `validate` checks configuration without deploying.

```bash
example_dir="$validation_dir/helm-3.1.1/module/examples/pinned-chart"
cat > "$example_dir/provider-version_override.tf" <<'EOF'
terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "= 3.1.1"
    }
  }
}
EOF
terraform -chdir="$example_dir" init -backend=false -input=false > "$validation_dir/example-init.log" 2>&1
terraform -chdir="$example_dir" validate > "$validation_dir/example-validate.log" 2>&1
printf 'init=0\nvalidate=0\n' > "$validation_dir/example-exit-codes.txt"
```

Check generated docs against a separate unchanged copy, so the runner-only provider constraint above cannot affect the reference table:

```bash
cp -R "$repo_root/modules/service" "$validation_dir/docs-module"
terraform-docs markdown table --lockfile=false \
  --output-file README.md --output-mode inject --output-check \
  --output-template "$(printf '<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->\n{{ .Content }}\n<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->')" \
  "$validation_dir/docs-module"
```

Record the terraform-docs version and exit code. Review the Podinfo pin `6.9.1`, two replicas, existing `default` namespace, provider prerequisites, basic example omission, chart-versus-module-version distinction, pin-adoption plan warning and Unreleased / Added entry. Validation does not prove the chart is available or deployed.

## 3. Preserve and reproduce before-and-after parity

This scenario is **not runnable from the supplied historical Markdown alone**. The original raw synthetic state and harness were not supplied. Obtain or construct an isolated synthetic fixture before running the commands below; record newly constructed fixtures as new evidence, not recovered originals.

Prepare the following under `$validation_dir/parity/`:

- A baseline source exported locally with `git archive v4.4.1 modules/service`, without switching branches, and a separate candidate source copy.
- For each provider, `baseline/`, `omitted/` and `null/` runner directories with local backends and identical root module call names, instance keys, release inputs and provider alias mappings. Change only module source and, for the null variant, the explicit `chart_version = null`.
- A singleton default `base` release and a keyed custom Podinfo release using an aliased Helm provider. The baseline must never receive the candidate-only input.
- One read-only `fixture.tfstate` per provider with both known installed releases, provider-compatible schema, resource addresses and provider references. Use the same fixture for all three variants.
- The exact same provider constraint and lock selection in all three directories for that provider. Provider 2.x and 3.x configuration syntax can differ across matrix rows, never within a comparison.
- Synthetic provider configuration that cannot read live kubeconfig or contact a real cluster. If an endpoint is necessary, provision an isolated fixture endpoint independently; do not weaken isolation to make a plan pass.

Example layout after preparation:

```text
.validation/parity/
├── 2.17.0/
│   ├── fixture.tfstate
│   ├── baseline/
│   ├── omitted/
│   └── null/
└── 3.1.1/
    ├── fixture.tfstate
    ├── baseline/
    ├── omitted/
    └── null/
```

After inspection confirms isolation, initialize and plan all three variants. The following commands deliberately fail if prerequisite files are absent.

```bash
for helm_version in 2.17.0 3.1.1; do
  matrix_dir="$validation_dir/parity/$helm_version"
  fixture="$matrix_dir/fixture.tfstate"
  test -f "$fixture"
  chmod a-w "$fixture"
  shasum -a 256 "$fixture" > "$matrix_dir/fixture-before.sha256"
  for variant in baseline omitted null; do
    runner="$matrix_dir/$variant"
    test -f "$runner/main.tf"
    terraform -chdir="$runner" init -backend=false -input=false > "$runner/init.log" 2>&1
    terraform -chdir="$runner" plan -refresh=false -lock=false -input=false \
      -detailed-exitcode -state="$fixture" -out="$runner/parity.tfplan" > "$runner/plan.log" 2>&1
    printf 'plan=0\n' > "$runner/exit-code.txt"
    terraform -chdir="$runner" show -json "$runner/parity.tfplan" > "$runner/plan.json"
    jq -e '
      [.resource_changes[] | select(.type == "helm_release")] as $releases
      | ($releases | length == 2)
        and all($releases[]; .change.actions == ["no-op"])
    ' "$runner/plan.json"
    jq -S '
      [.resource_changes[] | select(.type == "helm_release")
        | {address, provider_name,
           values: (.change.after |
             {name, namespace, chart, repository, version, values})}]
      | sort_by(.address)
    ' "$runner/plan.json" > "$runner/releases.json"
    jq -S '
      [.. | objects
        | select(.type? == "helm_release" and has("provider_config_key"))
        | {address, provider_config_key}]
      | sort_by(.address)
    ' "$runner/plan.json" > "$runner/provider-bindings.json"
    jq -e 'length == 2' "$runner/provider-bindings.json"
  done
  cmp "$matrix_dir/baseline/releases.json" "$matrix_dir/omitted/releases.json"
  cmp "$matrix_dir/baseline/releases.json" "$matrix_dir/null/releases.json"
  cmp "$matrix_dir/baseline/provider-bindings.json" "$matrix_dir/omitted/provider-bindings.json"
  cmp "$matrix_dir/baseline/provider-bindings.json" "$matrix_dir/null/provider-bindings.json"
  shasum -a 256 "$fixture" > "$matrix_dir/fixture-after.sha256"
  cmp "$matrix_dir/fixture-before.sha256" "$matrix_dir/fixture-after.sha256"
done
```

Under `set -e`, plan exit 2 (changes) or 1 (failure) stops this no-op scenario. Inspect the failed output and record the actual code; do not treat it as parity. Inspect full configuration/provider metadata and the fixture provider references independently to confirm the aliased binding really is unchanged. Compare lock selections and full release values as well as the selected fields above. Reject a baseline that is not a no-op before assessing the candidate.

## 4. Exact-pin resolution beyond mocks

Preserve the historical design: a controlled HTTPS repository and an isolated OCI registry, each with two distinct synthetic chart versions. Use the existing chart/repository inputs and one exact pin in disposable real-provider plan fixtures. Inspect requested version/source and actual resolved fixture artifact, including distinguishable content or digest. Keep release identity and values fixed; use no live cluster or apply.

The public HTTPS/OCI forwarding plans reported historically are not this controlled retrieval test. If real-provider planning does not retrieve a chart, record retrieval as unverified rather than inferring it from the version field. Fixture implementations and any later test extensions belong to the task/implementation stage; none is generated here.

## Evidence to retain

For every later run, retain source commits, tool versions, exact provider locks, commands, logs and exit codes; parity runs also need raw plan JSON, provider/address comparisons and before/after state checksums. Identify historical reports, new runs and unverified cases separately. All runtime artifacts remain under this feature package. No green CI job substitutes for a command outcome when the workflow allows failures.
