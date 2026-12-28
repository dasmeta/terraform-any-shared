# Changelog

This changelog follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- `modules/service` adds the optional `chart_version` input to pin the selected Helm chart. Omit it to keep the provider's existing version selection. ([PR #95](https://github.com/dasmeta/terraform-any-shared/pull/95), [DMVP-11322](https://tutorbot.atlassian.net/browse/DMVP-11322))

### Security

- `modules/event-exporter` now defaults to chart `0.1.5`, which masks secret values before events are sent to the webhook. Consumers that set `chart_version` must update it themselves. ([dasmeta/helm#248](https://github.com/dasmeta/helm/pull/248))

[Unreleased]: https://github.com/dasmeta/terraform-any-shared/compare/v4.4.1...HEAD
