# POA Quint Specification

This directory contains a formal specification of the POA module state machine written in [Quint](https://quint-lang.org/).

## What's here

| File                   | Purpose                                                      |
|------------------------|--------------------------------------------------------------|
| `poa.qnt`              | Top-level module: state, actions, invariants, temporal props |
| `poa_types.qnt`        | Common types: `Addr`, `Validator`, `Coin`, `Params`, etc.   |
| `poa_state.qnt`        | The variables defining a run's state                         |
| `poa_invariants.qnt`   | Safety invariants, exported for `quint run --invariant=…`    |

## Prerequisites

```bash
npm i -g @informalsystems/quint
# Optional for `make spec-verify`:
docker pull ghcr.io/informalsystems/apalache:latest
```

## Commands

```bash
# Type-check the spec.
make spec-typecheck

# Randomized simulation searching for invariant violations.
make spec-run

# Bounded exhaustive verification (slower).
make spec-verify
```

## Invariants at a glance

- **`authority_immutable`** — the authority address cannot change through normal message handlers.
- **`only_authority_adds_and_removes`** — only the configured authority can mutate the validator set.
- **`bond_denom_conserved`** — every add mints exactly `DefaultPowerReduction`, every remove burns exactly the validator's `tokens + sum(unbondingEntries)`.
- **`max_validators_respected`** — `|validators| ≤ params.maxValidators`.
- **`removed_validator_has_zero_tokens`** — a validator in the `Removed` status has no tokens and no pending unbonding entries.
- **`ante_blocks_user_staking`** — any `MsgDelegate`/`MsgUndelegate`/`MsgBeginRedelegate`/`MsgCancelUnbondingDelegation` from a non-authority signer is rejected at the ante layer.
- **`no_double_add`** — adding the same address twice in a row is impossible: the second call fails.

Run any single invariant with:

```bash
quint run --invariant=authority_immutable spec/poa.qnt
```

## Relating the spec to the Go code

Every invariant here has a counterpart unit or integration test in the Go code (see `docs/SPEC_PLAN.md` §7). When `quint run` surfaces a counterexample, the trace is saved as `*.itf.json` under `spec/testdata/` and mechanically translated to a Go table-driven test in `keeper/quint_replay_test.go`, which pins the fix.

## References

- Quint language tutorial: https://github.com/informalsystems/quint
- Apalache: https://apalache.informal.systems/
- Cosmos SDK POA native module (v0.54): https://docs.cosmos.network/
