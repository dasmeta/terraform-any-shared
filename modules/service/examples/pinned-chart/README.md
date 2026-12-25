# Pin a Podinfo chart

This example selects the [Podinfo chart](https://artifacthub.io/packages/helm/podinfo/podinfo/6.9.1), pins chart version `6.9.1`, and configures two replicas in the existing `default` namespace.

The example uses Helm provider 3.x and Kubernetes credentials from `~/.kube/config`. Review the active context before planning.

```shell
terraform init
terraform validate
terraform plan
```
