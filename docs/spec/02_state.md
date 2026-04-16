# State

All keys live under the module's root store key, which is the string
`"poa"`. Key layout is **preserved byte-for-byte** from the in-tree
predecessor at `github.com/xrplevm/node/v10/x/poa` so chains adopting
this module do not need a state migration.

## Top-level keys

| Key prefix                    | Value type                    | Purpose                                        |
|-------------------------------|-------------------------------|------------------------------------------------|
| `0x00` (`ParamsKey`)          | `poa.Params`                  | Module parameters (admins, max validators)     |
| `0x01` (`CachedBlockPowerKey`)| `sdk.Coins`                   | Cached consensus power at the current block    |
| `0x02` (`PowerIndexKey`)      | `sdk.ValAddress → power`      | Secondary index for validators by power        |
| `0x03` (`PendingValidatorsKey`)| `poa.Validator`              | Validators proposed but not yet in the set     |
| `0x04` (`UpdatesKey`)         | `poa.ValidatorUpdates`        | Per-block EndBlock update buffer               |
| `0x05` (`AuthorityKey`)       | `string` (bech32)             | The configured authority address               |

## Module account

A single `x/bank` module account named `"poa"` holds the entire bonded
supply of the bond denom. `MsgAddValidator` calls
`BankKeeper.MintCoins` into this account and subsequently delegates
through the staking keeper; `MsgRemoveValidator` withdraws and burns.

**Permissions:** `Minter`, `Burner`. These are required at app wiring
time — see `docs/spec/07_migration.md`.

## Invariants

The following invariants are asserted by `RegisterInvariants` during
crisis checks, and are formally checked by the Quint spec under
`spec/`:

1. `bond_denom_supply_conserved` — the module account balance equals
   `sum(validator.tokens) + sum(validator.unbondingEntries)` across all
   validators.
2. `max_validators_respected` — the number of active validators never
   exceeds `params.max_validators`.
3. `removed_validator_has_zero_tokens` — any validator whose status is
   `Removed` has zero tokens and no pending unbonding entries.

See [`spec/poa_invariants.qnt`](../../spec/poa_invariants.qnt) for the
formal statements.
