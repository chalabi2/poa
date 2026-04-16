# Changelog

All notable changes to this project are documented here. This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html) and [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Initial extraction of the Proof-of-Authority module from `github.com/xrplevm/node/x/poa` (which in turn forked from `github.com/liftedinit/manifest-ledger`).
- Dual SDK support: `release/v0.53.x` branch for Cosmos SDK v0.53.x; `main` branch tracking Cosmos SDK v0.54.x.
- New proto namespace `strangelove.poa.v1` alongside legacy `poa` namespace for backwards compatibility.
- Quint specification under `spec/` capturing the module state machine and safety invariants.
- Interchaintest E2E suite under `interchaintest/` driving a minimal `simd` through gov-gated validator add/remove flows.
- Unit test additions targeting >85% line coverage on `keeper/` and `ante/`.
- GitHub Actions workflows for lint, unit, interchaintest, Quint, coverage, release, CodeQL, and govulncheck.

### Changed

- Repository layout: `x/poa/*` flattened to top-level packages (`types/`, `keeper/`, `ante/`, `module/`, `simulation/`, `testutil/`).

### Backwards compatibility

- KV store key prefix (`"poa"`), module account name, error codespace, Amino type URLs, and legacy `/poa.Msg/*` proto URLs are preserved.

## [0.1.0-rc.1] — TBD

First public release candidate cut from the extraction. No state migration required for chains upgrading from the in-tree xrplevm/node POA module.
