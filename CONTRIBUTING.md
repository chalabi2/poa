# Contributing

Thanks for considering a contribution. This document explains how to get a change merged.

## Ground rules

- All contributions are licensed under **Apache-2.0** (see [`LICENSE`](./LICENSE)).
- Commits must include a **Developer Certificate of Origin** sign-off (`git commit -s`).
- Follow **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`).
- Be kind. See [`CODE_OF_CONDUCT.md`](./CODE_OF_CONDUCT.md).

## Development setup

Prerequisites:

- Go 1.23 or newer
- [`buf`](https://buf.build/docs/installation) for proto
- [`golangci-lint`](https://golangci-lint.run/) 1.60+
- Docker (for interchaintest)
- Node.js 20 + [`quint`](https://github.com/informalsystems/quint) for the spec

```bash
git clone https://github.com/chalabi2/poa
cd poa
go mod download
make test
```

## Workflow

1. Open an issue describing the change (unless it's a tiny fix).
2. Fork, branch, write code + tests.
3. Run the full local suite:
   ```bash
   make lint
   make test-cover
   make spec-run
   ```
4. Open a PR against `main` (for SDK v0.54 work) or the appropriate release branch (for v0.53 fixes).
5. Address review comments.
6. A maintainer merges once CI is green and reviews are approved.

## Adding tests

Every behavioral change requires either a unit test, an integration test, or both. Every new invariant should be mirrored in the Quint spec — both directions matter. See [`docs/plans/TEST_PLAN.md`](./docs/plans/TEST_PLAN.md).

## Dependency updates

Dependabot runs weekly for the root Go module, the `interchaintest/`
sub-module, and GitHub Actions. Related bumps are grouped (see
[`.github/dependabot.yml`](./.github/dependabot.yml)) so the PR load
stays small.

The [`automerge-dependabot`](./.github/workflows/automerge.yml) workflow
will auto-merge any Dependabot PR that is a **patch** or **minor**
semver bump once CI is green. **Major-version bumps always wait for
maintainer review** — they can shift Cosmos SDK behaviour in subtle
ways and need a human read.

If you open a non-Dependabot PR that touches `go.mod`, call out in the
description why the bump is safe and whether it's a patch / minor /
major step.

## Releases

Maintainers cut releases following [`docs/plans/RELEASE_PLAN.md`](./docs/plans/RELEASE_PLAN.md). Contributors do not tag directly.

## Getting help

Open a discussion, or email **chalabi@jchalabi.xyz** for non-security questions.
