# GitLab Runner chart default

Update `modules/gitlab-runner` to default to GitLab Runner Helm chart 0.94.2 (Runner 19.5.2). Preserve the explicit `chart_version` override and existing module interface.

Consumers who adopt the new module version without a chart override will upgrade their Runner; they must review chart compatibility, authentication, job draining and rollout validation. This is an intentional default behavior change requested by the operator.

Acceptance: default and explicit chart versions produce the expected Helm release plan; the chart renders with a representative authentication-token configuration; the upgrade and pinning implications are documented.
