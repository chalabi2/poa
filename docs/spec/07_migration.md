# Migration & integration

This document covers two cases:

1. **New chain.** You want to embed `github.com/chalabi2/poa` from day
   one.
2. **Existing chain.** You are already running
   `github.com/xrplevm/node/v10/x/poa` (the direct upstream of this
   fork), `github.com/strangelove-ventures/poa` (the shared root), or
   a consumer thereof such as `github.com/liftedinit/manifest-ledger`,
   and want to swap the import path for this extracted module.

## Picking a release

| Your SDK version       | POA branch            | Notes                                                                            |
|------------------------|-----------------------|----------------------------------------------------------------------------------|
| v0.53.x (incl. v0.53.6)| `release/v0.53.x`     | Used by xrplevm/node today. Tracks CometBFT v0.38.x and ibc-go v10.x.            |
| v0.54.x                | `release/v0.54.x`     | Default. Tracks CometBFT v0.39.x and ibc-go v11.x. Interop with native `x/poa` — see `01_concepts.md`. |
| latest / main          | `main`                | Tracks the newest tagged SDK minor. May churn between tags.                      |

Pin a tag, not a branch, in your `go.mod`.

## New chain wiring

Add the dependency:

```bash
go get github.com/chalabi2/poa@v0.54.0
```

In your `app.go`:

```go
import (
    poakeeper "github.com/chalabi2/poa/keeper"
    poamodule "github.com/chalabi2/poa/module"
    poatypes  "github.com/chalabi2/poa/types"
    poaante   "github.com/chalabi2/poa/ante"
)

// --- store keys ---
keys := storetypes.NewKVStoreKeys(
    // ...existing keys...
    poatypes.StoreKey,
)

// --- module account permissions ---
maccPerms := map[string][]string{
    // ...existing...
    poatypes.ModuleName: {authtypes.Minter, authtypes.Burner},
}

// --- keeper ---
app.POAKeeper = poakeeper.NewKeeper(
    appCodec,
    runtime.NewKVStoreService(keys[poatypes.StoreKey]),
    app.AccountKeeper,
    app.BankKeeper,
    app.StakingKeeper,
    app.SlashingKeeper,
    authtypes.NewModuleAddress(govtypes.ModuleName).String(), // authority
    logger,
)

// --- module manager ---
app.ModuleManager = module.NewManager(
    // ...existing modules...
    poamodule.NewAppModule(appCodec, app.POAKeeper),
)

// --- ante decorator ---
// Insert poaante.NewPOAAnteDecorator AFTER the auth ante decorators
// and BEFORE the staking message handlers. See ante/ante.go in the
// reference testsim binary for the canonical chain.
```

## Existing chain — migrating from an in-tree module

No state migration is required as long as the chain you're migrating
from is one of:

- `github.com/xrplevm/node/v10/x/poa` (any version) — direct upstream,
  byte-identical on-chain state
- `github.com/strangelove-ventures/poa` (any version) — shared root
- Any downstream of either of the above (for example,
  `github.com/liftedinit/manifest-ledger`, which consumes the
  Strangelove module as a go.mod dependency)

The extracted module preserves:

- **Store key** `"poa"` and the exact key prefix bytes
- **Module account name** `"poa"` with `{Minter, Burner}` permissions
- **Codespace** `"poa"` (error codes match)
- **Amino concrete names** `poa/AddValidator`, `poa/RemoveValidator`
- **Legacy proto typeURLs** registered side-by-side with the current ones

Migration procedure on a running chain:

1. Update `go.mod` to add `github.com/chalabi2/poa` at the right tag.
2. Rewrite import paths: `sed -i 's|github.com/xrplevm/node/v10/x/poa|github.com/chalabi2/poa|g' app.go ante/*.go cmd/...`.
3. Delete the in-tree `x/poa` directory.
4. `go mod tidy` and rebuild.
5. Run the chain with `--halt-height <upgrade-height>` once; after
   halt, run the new binary. No state migration hook is required.

Because the import paths for the **types package** also change, any
external indexer/IBC logic that unmarshals `poa.MsgAddValidator` via
the old typeURL continues to work: the new module registers both
typeURLs on the interface registry.

## Verifying a migration

Run the `TestLegacyAminoMsgStillDecodes` and
`TestHistoricGovProposalReplay` tests under `interchaintest/` against
a chain image built from your updated binary. They replay real
historical transactions / gov proposals to prove wire compatibility.
