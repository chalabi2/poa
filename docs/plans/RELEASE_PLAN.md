# POA Module — Release Plan

## 1. SDK compatibility matrix & branch strategy

| Branch                     | SDK range          | ibc-go    | CometBFT  | Status        | Notes                                               |
|----------------------------|--------------------|-----------|-----------|---------------|-----------------------------------------------------|
| `main`                     | v0.54.x            | v11.x     | v0.39.x   | active dev    | Canonical. New features land here first.            |
| `release/v0.54.x`          | v0.54.x            | v11.x     | v0.39.x   | patch-only    | Cut from `main` at each minor.                      |
| `release/v0.53.x`          | v0.53.x            | v10.x     | v0.38.x   | supported     | Drop-in for `xrplevm/node` today.                   |
| `release/v0.50.x` (optional) | v0.50.x          | v8.x      | v0.38.x   | frozen @ LTS  | Only if a community chain still pins v0.50.        |

Why maintain v0.53? Chains on v0.53 (including `xrplevm/node`) cannot jump to v0.54 immediately — v0.54 has its own upgrade handler, and some of those chains haven't budgeted that upgrade. The v0.53 branch exists to give them a clean `github.com/chalabi2/poa` import today without changing anything else.

Why `main` tracks v0.54? Because v0.54 is the latest stable Cosmos SDK release line *and* it introduces a native PoA module. Positioning (§5) addresses what this means for the project.

## 2. Semver & tagging

- Tags follow `vMAJOR.MINOR.PATCH` semantic versioning.
- `main` is always tagged as `v1.x.y` once stable; pre-stable releases use `v0.x.y` with `-rc.N` suffixes.
- Release branches are tagged independently:
  - `release/v0.54.x` → `v1.0.0`, `v1.0.1`, `v1.1.0`, …
  - `release/v0.53.x` → `v0.53.0`, `v0.53.1`, … (MINOR mirrors SDK minor for clarity)
- A `v1.0.0` on main implies **no backwards-incompatible Go API changes** on the `main` branch without a `v2.0.0` bump. The proto namespace is allowed to add `v2` alongside `v1`.

## 3. Release cadence

- Monthly minor releases on `main` so long as there are shippable changes.
- Patches cut on demand (CVEs within 48h, non-critical within a week).
- Every Cosmos SDK patch on a supported minor gets a POA patch within 1 week.

## 4. Release process (mechanical)

Pre-release checklist (auto-enforced via `release.yml`):

1. Green CI on the target branch (lint, unit, interchaintest, quint).
2. `CHANGELOG.md` updated; top section is the new version + today's date + summary.
3. Coverage ≥85%.
4. No open `priority:release-blocker` issues.
5. Dependencies updated: `go mod tidy`, `go mod verify`, `go list -deps -u ./...` reviewed.
6. SBOM generated (`syft .`), attached to the GitHub release.
7. Container image (for interchaintest simd) tagged and signed with `cosign`.

Steps:

```bash
# On release branch
git checkout release/v0.54.x
git pull
# Update CHANGELOG.md, bump VERSION file, commit
git commit -am "chore: release v1.0.3"
git tag -s v1.0.3 -m "v1.0.3"
git push origin release/v0.54.x v1.0.3
# release.yml runs goreleaser → creates GitHub Release with notes, SBOM, checksums
```

Automated release notes use `git-chglog` + `gh release create --generate-notes` as a fallback.

## 5. Positioning vs. native Cosmos SDK v0.54 PoA

Cosmos SDK v0.54 ships a native `x/poa`-style mechanism. This project continues to matter because:

1. **v0.53 line has no native PoA**, and several live chains are on v0.53. Those chains need an external module — this one.
2. **Different opinionated surface.** The SDK's native PoA is designed for the SDK's reference staking keeper; this module is positioned as a drop-in for the existing `xrplevm/node` + `manifest-ledger` heritage, with matching on-chain proto/event schema.
3. **Custom ante policy.** This module ships a restrictive `PoaDecorator` that blocks user-initiated delegation flows outright. The native SDK PoA uses a different approach. Chains that want the hard-block semantics will keep preferring this module.

The README will state this plainly in a "When to use this vs SDK v0.54 native PoA" section so consumers self-select correctly.

## 6. Deprecation policy

- Any breaking Go API change: minimum one minor-release window with a `Deprecated: ...` godoc notice before removal.
- Proto: additive-only on any given major. Field renames go through `reserved`. Removing a field requires a new proto major version (`strangelove.poa.v2`).
- Storage keys: immutable within a major. Any key change requires a migration in `keeper/migrations/`.

## 7. Security

- `SECURITY.md` with responsible-disclosure email (user to fill in) and GPG key.
- GitHub Security Advisories enabled, private vuln reporting on.
- Dependabot + `govulncheck` weekly cron.
- `cosign`-signed tags (keyless OIDC via Sigstore) from v1.0.0 onward.
- Third-party audit *recommended* before `v1.0.0`; budget ≈$20–40k, scope: keeper, ante, genesis migrations, Quint spec match.

## 8. Licensing & attribution

- License: **Apache-2.0** (permissive, patent grant, compatible with Cosmos ecosystem).
- `LICENSE` at repo root.
- `NOTICE` attributes original work:
  - `Copyright (c) 2023 Liftedinit / Strangelove Ventures — Manifest Ledger POA module`
  - `Copyright (c) 2024 Peersyst / XRPL EVM — xrplevm/node fork`
  - `Copyright (c) 2026 chalabi2 — extraction, modernization, and standalone packaging`
- All new files carry SPDX header: `// SPDX-License-Identifier: Apache-2.0`.

## 9. Community & governance

- `CODE_OF_CONDUCT.md` (Contributor Covenant v2.1).
- `CONTRIBUTING.md` covering: DCO sign-off, commit convention (Conventional Commits), PR template, review SLA.
- `MAINTAINERS.md` listing current maintainers and approval quorum.
- Issue templates: `bug_report`, `feature_request`, `sdk_compat`, `security_disclosure` (routes to email).

## 10. CI workflow inventory (`.github/workflows/`)

| File                  | Trigger               | Purpose                                                    |
|-----------------------|-----------------------|------------------------------------------------------------|
| `lint.yml`            | push, PR              | `golangci-lint`, `buf lint`, `gofmt`, `proto format check` |
| `test.yml`            | push, PR              | Matrix: go 1.23 × {sdk 0.53, sdk 0.54}, race, coverage     |
| `interchaintest.yml`  | push, PR (changed)    | Build simd image, run IC tests in parallel                 |
| `quint.yml`           | push, PR              | Typecheck + randomized run                                 |
| `verify.yml`          | nightly cron          | Apalache bounded verification; fuzz                        |
| `release.yml`         | tag push `v*`         | Goreleaser, SBOM, cosign sign                              |
| `dependabot.yml`      | schedule              | Go modules weekly, GH Actions weekly                       |
| `codeql.yml`          | weekly + PR           | Go analysis                                                |
| `govulncheck.yml`     | weekly                | Cosmos SDK dep vuln scan                                   |

## 11. Documentation & discoverability

- `README.md`: what it does, compat matrix, 30-second integration snippet, links to spec.
- `docs/spec/` — formal module spec in 7 canonical files (concepts, state, msgs, events, params, client, migration).
- Quint spec diagram exported via `quint docs` → `docs/spec/state_machine.md`.
- `pkg.go.dev` page ensured by pushing a tag and triggering `proxy.golang.org` fetch.
- Blog post draft: "Extracting PoA: a standalone module for Cosmos SDK v0.53 & v0.54" — published on repo's GH Pages.

## 12. Rollout to `xrplevm/node`

Phase 1 — internal (today → 2 weeks):
- Tag `v0.53.0-rc.1` on `release/v0.53.x`.
- Open a branch in `xrplevm/node` that swaps `github.com/xrplevm/node/v10/x/poa` for `github.com/chalabi2/poa v0.53.0-rc.1`.
- Run full xrplevm test suite; iterate.

Phase 2 — public RC (weeks 2-4):
- Tag `v0.53.0` once xrplevm branch passes.
- Announce on Cosmos forum + Discord (`#modules-dev`).
- Invite manifest-ledger maintainers to review.

Phase 3 — GA (weeks 4-6):
- Tag `v1.0.0` on `main` (SDK v0.54) once independent audit or thorough community review complete.
- xrplevm/node upgrade PR merged, POA code deleted from that repo.

Phase 4 — lifecycle:
- Maintain per cadence §3.
- Dual-release every SDK patch within 1 week.

## 13. Sunset plan (if adoption fails)

If, 6 months after `v1.0.0`, no chain besides a local fork uses this module: mark `main` as `archived`, freeze at last-good tag, keep `release/v0.53.x` alive only as long as xrplevm needs it, then archive.

## 14. Minimum viable v0.1.0-rc.1 (this session's implementation target)

The first tag to cut in this session represents a working, backwards-compatible extraction:

- `go build ./...` clean
- `go test -race ./...` green
- Interchaintest `TestE2E_Bootstrap` + `TestE2E_GovAddValidator_Happy` green
- `quint typecheck` + `quint run --max-samples=1000` green
- README + SPEC present
- License, NOTICE, CI workflows scaffolded (may be red until secrets added)

Anything beyond that (full test matrix, audit, blog post) is follow-up.
