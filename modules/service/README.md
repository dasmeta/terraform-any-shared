# service

Use this module to deploy the DasMeta `base` chart or select another Helm
chart with `chart` and `repository`. Pass chart settings through `helm_values`.

Set `chart_version` to pin the selected chart to an exact version. Omit it or
pass `null` to keep the Helm provider's existing version selection. Terraform's
`version` argument on a registry module call selects the Terraform module
release. For an existing release, use its installed chart version if you want
to pin it without requesting a chart upgrade, and review the plan. Removing
the pin or setting it to null retains the existing release version with Helm
providers 2.17.0 and 3.1.1.

## Documentation

- [Pinned Podinfo example](examples/pinned-chart/)
- [Default chart example](examples/basic/)
- [Changelog](../../CHANGELOG.md)

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

No requirements.

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_helm"></a> [helm](#provider\_helm) | n/a |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [helm_release.service](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_chart"></a> [chart](#input\_chart) | The name of the Helm chart to deploy. | `string` | `"base"` | no |
| <a name="input_chart_version"></a> [chart\_version](#input\_chart\_version) | Exact version of the selected Helm chart. Leave null to use the Helm provider's version selection. | `string` | `null` | no |
| <a name="input_helm_values"></a> [helm\_values](#input\_helm\_values) | Values which is overwrite chart defaults | `any` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Service names | `string` | n/a | yes |
| <a name="input_namespace"></a> [namespace](#input\_namespace) | Namespace | `string` | n/a | yes |
| <a name="input_repository"></a> [repository](#input\_repository) | The URL of the Helm chart repository. | `string` | `"https://dasmeta.github.io/helm/"` | no |

## Outputs

No outputs.
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
