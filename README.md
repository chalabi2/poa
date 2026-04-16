# poa — a standalone Cosmos SDK Proof-of-Authority module

[![License](https://img.shields.io/badge/license-Apache--2.0-blue)](./LICENSE)
[![Go Reference](https://pkg.go.dev/badge/github.com/chalabi2/poa.svg)](https://pkg.go.dev/github.com/chalabi2/poa)
![SDK v0.53](https://img.shields.io/badge/cosmos--sdk-v0.53.x-green)
![SDK v0.54](https://img.shields.io/badge/cosmos--sdk-v0.54.x-green)

`poa` is a drop-in Cosmos SDK module that lets a single authority address (typically the gov module account) add and remove validators, while blocking any user-initiated staking traffic at the ante layer. It is a standalone extraction of the Proof-of-Authority module originally authored for [`liftedinit/manifest-ledger`](https://github.com/liftedinit/manifest-ledger) and later forked into [`xrplevm/node`](https://github.com/xrplevm/node), modernized for the latest Cosmos SDK and packaged so that it can be imported into any chain without bringing the rest of those repositories along.

## When to use this module

Use `poa` when you want:

- a permissioned validator set controlled by a single on-chain authority (gov, multisig, or a custom msg router),
- hard-blocked user staking — no `MsgDelegate`, `MsgUndelegate`, `MsgBeginRedelegate`, or `MsgCancelUnbondingDelegation` from ordinary signers,
- a minimal, drop-in module that keeps the battle-tested `x/staking` module as the source of truth.

Use the native Cosmos SDK v0.54 `x/poa` if you want what the SDK team ships by default and you are starting a fresh chain on v0.54. This module remains useful for chains on v0.53 and for chains that want the stricter ante policy.

## Compatibility

| This module tag       | Cosmos SDK | ibc-go | CometBFT | Status      |
|-----------------------|------------|--------|----------|-------------|
| `v1.x` (main)         | v0.54.x    | v11.x  | v0.39.x  | active      |
| `v0.53.x`             | v0.53.x    | v10.x  | v0.38.x  | supported   |

Release branches track SDK minors. See [`docs/spec/07_migration.md`](./docs/spec/07_migration.md).

## Install

```bash
go get github.com/chalabi2/poa@latest
```

## Integrate

```go
import (
    poamodule "github.com/chalabi2/poa/module"
    poakeeper "github.com/chalabi2/poa/keeper"
    poatypes  "github.com/chalabi2/poa/types"
    poaante   "github.com/chalabi2/poa/ante"

    authtypes "github.com/cosmos/cosmos-sdk/x/auth/types"
    govtypes  "github.com/cosmos/cosmos-sdk/x/gov/types"
)

// 1. Grant the module account Minter + Burner permissions.
maccPerms[poatypes.ModuleName] = []string{authtypes.Minter, authtypes.Burner}

// 2. Construct the keeper.
app.PoAKeeper = poakeeper.NewKeeper(
    appCodec,
    app.GetSubspace(poatypes.ModuleName),
    app.MsgServiceRouter(),
    app.BankKeeper,
    app.StakingKeeper,
    authtypes.NewModuleAddress(govtypes.ModuleName).String(),
)

// 3. Register the module with the module manager.
app.mm.RegisterModule(
    poamodule.NewAppModule(
        appCodec,
        *app.PoAKeeper,
        app.BankKeeper,
        app.StakingKeeper,
        app.AccountKeeper,
        app.interfaceRegistry,
    ),
)

// 4. Insert the ante decorator early in the staking-related chain.
anteHandler, err := ante.NewAnteHandler(ante.HandlerOptions{
    // ... your standard options ...
    ExtensionOptions: []sdk.AnteDecorator{ poaante.NewPoaDecorator() },
})
```

See [`docs/spec/06_client.md`](./docs/spec/06_client.md) for CLI examples (`tx poa add-validator …`, `tx poa remove-validator …`).

## Backwards compatibility

The module preserves:

- store key prefix `"poa"`
- module account name `"poa"`
- error codespace `"poa"`
- Amino type URLs `poa/AddValidator`, `poa/RemoveValidator`
- legacy proto type URLs `/poa.Msg/AddValidator`, `/poa.Msg/RemoveValidator` (accepted alongside the new `/strangelove.poa.v1.Msg/*` URLs)

This means a chain can swap the in-tree module for `github.com/chalabi2/poa` without a state migration. New URLs are additive.

## Spec

Formal behavior is captured in a Quint specification under [`spec/`](./spec/), typechecked in CI. See [`SPEC_PLAN.md`](./docs/SPEC_PLAN.md) for invariants and replay procedure.

## Testing

- **Unit**: `make test`
- **Race + coverage**: `make test-cover`
- **Interchaintest E2E**: `make test-ictest`
- **Quint randomized run**: `make spec-run`
- **Fuzz**: `make test-fuzz`

## Contributing

See [`CONTRIBUTING.md`](./CONTRIBUTING.md). All contributions are under Apache-2.0.

## Security

Report vulnerabilities privately to **chalabi@jchalabi.xyz**. See [`SECURITY.md`](./SECURITY.md).

## Maintainer

[chalabi2](https://github.com/chalabi2) — chalabi@jchalabi.xyz

## Credits

- Original module: [liftedinit/manifest-ledger](https://github.com/liftedinit/manifest-ledger)
- Fork: [xrplevm/node](https://github.com/xrplevm/node)
