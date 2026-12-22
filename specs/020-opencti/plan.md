# Implementation plan

Use an isolated copy of terraform-any-shared at the locally observed origin/main commit, with the untracked module and Spec Kit drafts copied in. Keep the direct Helm release from the draft because the service module on this baseline has no version input. Use the OpenCTI chart's existing Secret, volume, single-node, persistence and sizing interfaces. Search security configuration and PKI come from existing Secrets. Limit ingress via Kubernetes policies tied to rendered pod labels.

Check Terraform configuration, mock-provider plans and the rendered Kubernetes resources with synthetic inputs. Record offline evidence and outstanding runtime checks in the module documentation. Reuse the R6 decisions and preserve the delivery Change Set.
