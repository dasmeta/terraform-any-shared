# Changelog

## [Unreleased]

### Added

- Added the `opencti` module for a private, persistent OpenCTI CE stack with existing Secret references and verified OpenSearch TLS. [DMVP-11215](https://tutorbot.atlassian.net/browse/DMVP-11215)

### Changed

- Support optional CPU and memory limits and enforce the minimum OpenSearch memory request for the bundled heap.

### Fixed

- Reject CPU and memory limits below their requests during Terraform planning.
