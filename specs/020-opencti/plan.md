# Implementation plan

Use an isolated copy of terraform-any-shared at the locally observed origin/main commit, with the untracked module and Spec Kit drafts copied in. Keep the direct Helm release from the draft because the service module on this baseline has no version input. Use the OpenCTI chart's existing Secret, volume, single-node, persistence and sizing interfaces. Search security configuration and PKI come from existing Secrets. Limit ingress via Kubernetes policies tied to rendered pod labels.

Check Terraform configuration, mock-provider plans and the rendered Kubernetes resources with synthetic inputs. Record offline evidence and outstanding runtime checks in the module documentation. Reuse the R6 decisions and preserve the delivery Change Set.

## Review follow-up

Add one offline OpenCTI CI job alongside the shared Terraform test matrix. Keep OpenCTI isolated from the reusable actions' environment credentials and global pre-commit output. Check the generated module docs and compare the Terraform policy selectors and ports with the pinned chart render in that job. Accept narrowly typed container resource limits. Keep the fixed heap and enforce the 8Gi minimum OpenSearch request; retain module ownership of security-critical chart settings.

The re-review identified resource limits that can pass planning below their requests. Add a Helm release precondition that compares explicitly supplied limits with their corresponding requests after normalizing Kubernetes quantities. Keep the current inputs and chart values.
