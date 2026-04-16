# POA Module — Extraction Plan

Target repo: `github.com/chalabi2/poa`
Source: `github.com/xrplevm/node/v10/x/poa` (and `proto/poa/*.proto`)

## 1. What we are extracting

The POA module in `xrplevm/node` is a ~7,900-line Go package that sits on top of `x/staking` and gates validator-set changes behind a single authority address (the gov module account). Its responsibilities:

- `MsgAddValidator` — mint 1 `DefaultPowerReduction` bond coin for a fresh address, route `MsgCreateValidator` internally, emit event.
- `MsgRemoveValidator` — slash unbondings, burn validator tokens, unbond self-delegation, emit event.
- `PoaDecorator` ante handler — blocks user-initiated `MsgDelegate`, `MsgUndelegate`, `MsgBeginRedelegate`, `MsgCancelUnbondingDelegation`.
- Genesis, params (currently empty `Params`), Amino/codec registration, gRPC + gateway, simulation.
- Tooling: mocks, testutil helpers for keeper tests.

Things it is NOT: it does not maintain its own validator set. The source of truth remains `x/staking`. POA is a thin authority-gated control plane.

## 2. Target directory layout (new repo)

```
github.com/chalabi2/poa
├── LICENSE                         # Apache-2.0
├── README.md
├── CHANGELOG.md
├── CONTRIBUTING.md
├── SECURITY.md
├── go.mod                          # module github.com/chalabi2/poa
├── go.sum
├── Makefile
├── .golangci.yml
├── .goreleaser.yml                 # optional, for tagged releases
├── .github/
│   ├── workflows/
│   │   ├── lint.yml
│   │   ├── test.yml                # unit + coverage
│   │   ├── interchaintest.yml
│   │   ├── quint.yml
│   │   └── release.yml
│   ├── CODEOWNERS
│   └── dependabot.yml
├── docs/
│   ├── spec/01_concepts.md
│   ├── spec/02_state.md
│   ├── spec/03_messages.md
│   ├── spec/04_events.md
│   ├── spec/05_params.md
│   ├── spec/06_client.md
│   └── spec/07_migration.md
├── proto/
│   ├── buf.yaml
│   ├── buf.gen.gogo.yaml
│   ├── buf.lock
│   └── strangelove/poa/v1/
│       ├── genesis.proto
│       ├── params.proto
│       ├── query.proto
│       └── tx.proto
├── scripts/
│   ├── protocgen.sh
│   └── mockgen.sh
├── types/
│   ├── codec.go
│   ├── errors.go
│   ├── events.go
│   ├── expected_keepers.go
│   ├── genesis.go
│   ├── genesis.pb.go               # generated
│   ├── keys.go
│   ├── message_add_validator.go
│   ├── message_remove_validator.go
│   ├── params.go
│   ├── params.pb.go                # generated
│   ├── query.pb.go                 # generated
│   ├── query.pb.gw.go              # generated
│   ├── tx.pb.go                    # generated
│   └── legacy/                     # kept for wire-compat (see §5)
│       ├── genesis.pb.go
│       ├── params.pb.go
│       ├── query.pb.go
│       ├── query.pb.gw.go
│       └── tx.pb.go
├── keeper/
│   ├── keeper.go
│   ├── genesis.go
│   ├── msg_server.go
│   ├── msg_server_add_validator.go
│   ├── msg_server_remove_validator.go
│   ├── params.go
│   ├── query.go
│   ├── query_params.go
│   ├── keeper_test.go
│   ├── common_test.go
│   ├── msg_server_add_validator_test.go
│   └── msg_server_remove_validator_test.go
├── ante/
│   ├── poa.go
│   └── poa_test.go
├── simulation/
│   ├── proposals.go
│   └── proposals_test.go
├── testutil/
│   ├── keys.go
│   ├── keys_mock.go
│   ├── staking_hooks.go
│   ├── staking_hooks_mock.go
│   ├── tx.go
│   ├── tx_mock.go
│   ├── expected_msg_server.go
│   └── expected_msg_server_mock.go
├── module/
│   └── module.go                   # AppModule / AppModuleBasic / simulation
├── spec/                           # Quint
│   ├── poa.qnt
│   ├── poa_state.qnt
│   ├── poa_invariants.qnt
│   └── README.md
└── interchaintest/
    ├── go.mod                      # separate module (heavy deps)
    ├── setup_test.go
    ├── add_validator_test.go
    ├── remove_validator_test.go
    ├── ante_block_test.go
    ├── upgrade_test.go
    ├── testdata/genesis.json
    └── testsim/
        └── simd/                   # tiny app-wired simd for tests
            ├── main.go
            └── app/app.go
```

Rationale:
- `module/` as a subpackage avoids the `package poa` naming clash when consumers do `import "github.com/chalabi2/poa"` and also want `import poamodule "github.com/chalabi2/poa/module"`.
- Proto package namespaced to `strangelove.poa.v1` (see §4). This is the only wire-breaking move and is controlled via a legacy descriptor set.
- `interchaintest/` is a separate Go module — it pulls in a full SDK binary and shouldn't bloat consumers' dep graph.

## 3. File-by-file migration map

| Source (xrplevm/node)                                    | Target (chalabi2/poa)                          | Transform                                                        |
|----------------------------------------------------------|------------------------------------------------|------------------------------------------------------------------|
| `x/poa/module.go`                                        | `module/module.go`                             | Rewrite imports; package rename `poa` → `poamodule`              |
| `x/poa/module_simulation.go`                             | `module/simulation.go`                         | Drop dep on `testutil/sample`; use `simtypes.RandomAccounts`     |
| `x/poa/keeper/*.go`                                      | `keeper/*.go`                                  | Rewrite imports                                                  |
| `x/poa/ante/poa.go`                                      | `ante/poa.go`                                  | No change (self-contained)                                       |
| `x/poa/ante/poa_test.go`                                 | `ante/poa_test.go`                             | Rewrite testutil import                                          |
| `x/poa/simulation/*.go`                                  | `simulation/*.go`                              | Rewrite imports                                                  |
| `x/poa/testutil/*.go` (hand-written)                     | `testutil/*.go`                                | Rewrite imports                                                  |
| `x/poa/testutil/*_mock.go` (gomock-generated)            | `testutil/*_mock.go`                           | Regenerate via `scripts/mockgen.sh`                              |
| `x/poa/types/*.go` (hand-written)                        | `types/*.go`                                   | Rewrite imports; add JSON tags if needed                         |
| `x/poa/types/*.pb.go` (generated)                        | `types/*.pb.go`                                | Regenerate from new proto                                        |
| `x/poa/types/legacy/*.pb.go`                             | `types/legacy/*.pb.go`                         | Copy as-is (immutable, used for decoding old state/txs)          |
| `proto/poa/*.proto`                                      | `proto/strangelove/poa/v1/*.proto`             | Change `package poa;` → `package strangelove.poa.v1;`; change `go_package` to new path; keep field numbers and msg names byte-identical |

## 4. Proto package strategy (backwards compatibility)

This is the trickiest part. The existing module emits messages with proto package `poa` (not `poa.v1`) and `Msg`-service fully-qualified name `/poa.Msg/AddValidator`. Any chain that has already persisted these on-chain *must* keep the ability to decode them.

Approach:
- **Canonical proto (main branch)**: namespace as `strangelove.poa.v1` with `go_package = github.com/chalabi2/poa/types`. New chains adopt this.
- **Legacy compatibility shim (`types/legacy/*.pb.go`)**: kept verbatim from xrplevm/node (proto package `poa`). Registered via `RegisterLegacyInterfaces(registry)` so that any historical tx bytes still deserialize. The legacy messages are *marked deprecated* and must not be produced by new signers.
- **Release branches** (`release/v0.53.x`): keep the original `poa` proto namespace to remain drop-in compatible with `xrplevm/node` without touching state or ante rules. This is the branch chains like xrplevm would pin.
- **Typed URLs emitted by new `v1.0`**: `/strangelove.poa.v1.MsgAddValidator`. Handlers register *both* typed URLs via `msgservice.RegisterMsgServiceDesc` on the interface registry so anyone using the older URL in a governance proposal is still accepted. (Implementation pattern: generate both descriptor sets, register both; route both through the same handler.)

Backwards-compat summary:

| Concern                              | Behavior                                              |
|--------------------------------------|-------------------------------------------------------|
| KV store key prefix                  | `"poa"` (unchanged)                                  |
| Module account name                  | `"poa"` (unchanged)                                  |
| Error codespace                      | `"poa"` (unchanged)                                  |
| Params schema                        | unchanged (`Params{}`)                                |
| Old `/poa.Msg/*` URLs                | still accepted (legacy codec registered)              |
| New `/strangelove.poa.v1.Msg/*` URLs | accepted, emitted by CLI                              |
| Genesis JSON                         | same shape; new field `module.v1` sentinel allowed    |
| Amino type URLs                      | `poa/AddValidator`, `poa/RemoveValidator` unchanged   |

## 5. Go import rewrite map

Replace tokens across all ported files. Concretely:

```
github.com/xrplevm/node/v10/x/poa/types       → github.com/chalabi2/poa/types
github.com/xrplevm/node/v10/x/poa/keeper      → github.com/chalabi2/poa/keeper
github.com/xrplevm/node/v10/x/poa/testutil    → github.com/chalabi2/poa/testutil
github.com/xrplevm/node/v10/x/poa/simulation  → github.com/chalabi2/poa/simulation
github.com/xrplevm/node/v10/x/poa/ante        → github.com/chalabi2/poa/ante
github.com/xrplevm/node/v10/x/poa             → github.com/chalabi2/poa/module
github.com/xrplevm/node/v10/testutil/sample   → (dropped — inlined)
```

One-shot sed (run after copying files in place):

```
find . -name '*.go' -print0 | xargs -0 gsed -i \
  -e 's|github.com/xrplevm/node/v10/x/poa/types|github.com/chalabi2/poa/types|g' \
  -e 's|github.com/xrplevm/node/v10/x/poa/keeper|github.com/chalabi2/poa/keeper|g' \
  -e 's|github.com/xrplevm/node/v10/x/poa/testutil|github.com/chalabi2/poa/testutil|g' \
  -e 's|github.com/xrplevm/node/v10/x/poa/simulation|github.com/chalabi2/poa/simulation|g' \
  -e 's|github.com/xrplevm/node/v10/x/poa/ante|github.com/chalabi2/poa/ante|g' \
  -e 's|github.com/xrplevm/node/v10/x/poa|github.com/chalabi2/poa/module|g'
```

## 6. Dependency pruning

`x/poa` depends on the `sample` package in xrplevm/node only inside `module_simulation.go`:

```go
"github.com/xrplevm/node/v10/testutil/sample"
...
_ = sample.AccAddress
```

That's a dead blank-import used to silence an unused-import warning from old Starport scaffolding. We drop the reference.

## 7. New `go.mod` (main branch, SDK v0.54)

```
module github.com/chalabi2/poa

go 1.23

require (
    cosmossdk.io/core v1.0.0
    cosmossdk.io/errors v1.0.2
    cosmossdk.io/log v1.6.1
    cosmossdk.io/math v1.5.3
    cosmossdk.io/store v1.1.2
    github.com/cometbft/cometbft v0.39.x
    github.com/cosmos/cosmos-proto v1.0.0-beta.5
    github.com/cosmos/cosmos-sdk v0.54.x  // pinned to latest stable v0.54 tag
    github.com/cosmos/gogoproto v1.7.2
    github.com/golang/mock v1.6.0
    github.com/grpc-ecosystem/grpc-gateway v1.16.0
    github.com/stretchr/testify v1.10.0
    google.golang.org/grpc v1.66.2
)
```

`interchaintest/go.mod` pins heavier deps (`github.com/strangelove-ventures/interchaintest/v10`, `github.com/docker/docker`, etc.) without polluting consumers.

## 8. Dead-code & scaffolding cleanup (during port)

Remove or rewrite:

- Starport scaffolding comments (`// this line is used by starport scaffolding # …`).
- `DefaultIndex` constant in `types/genesis.go` — unused.
- `var _ types.QueryServer = Keeper{}` in `keeper/query.go` duplicates the line already present at the top of `keeper/keeper.go` (`var _ types.QueryServer = Querier{}`). Keep the `Keeper`-receiver form; delete the `Querier` type (it adds no behavior).
- `RegisterInvariants` no-op can be replaced with a real positive-supply invariant (see TEST_PLAN.md §4).

## 9. Step-by-step execution order

1. Request directory mount for `~/Code/poa` (or chosen path).
2. `git init`, add `LICENSE` (Apache-2.0), `README.md` stub, `.gitignore`, `.golangci.yml`, `CHANGELOG.md`.
3. Create directory skeleton per §2.
4. Copy proto sources, rewrite package + go_package, commit "proto: import sources from xrplevm/node".
5. Regenerate `*.pb.go` via the protoc image (same one the source repo uses).
6. Copy `types/*.go` non-generated files, run import rewrite, commit.
7. Copy `keeper/`, `ante/`, `simulation/`, `testutil/`, `module/` in that order; rewrite imports; run `go mod tidy`; commit each.
8. `go build ./...` then `go test ./...` — fix fallout (expected: unused imports from removed sample package, Starport markers, mock regeneration).
9. Add `interchaintest/` sub-module with a minimal `simd` wired to POA (see TEST_PLAN §3).
10. Add `spec/poa.qnt` per SPEC_PLAN.
11. Wire up GitHub Actions.
12. Tag `v0.1.0-rc.1` once CI is green.

## 10. Integration snippet for consumers (for README)

```go
// app.go
import (
    poamodule "github.com/chalabi2/poa/module"
    poakeeper "github.com/chalabi2/poa/keeper"
    poatypes  "github.com/chalabi2/poa/types"
    poaante   "github.com/chalabi2/poa/ante"
)

maccPerms[poatypes.ModuleName] = []string{authtypes.Minter, authtypes.Burner}

app.PoAKeeper = poakeeper.NewKeeper(
    appCodec,
    app.GetSubspace(poatypes.ModuleName),
    app.MsgServiceRouter(),
    app.BankKeeper,
    app.StakingKeeper,
    authtypes.NewModuleAddress(govtypes.ModuleName).String(),
)

app.mm.RegisterModule(poamodule.NewAppModule(
    appCodec, *app.PoAKeeper, app.BankKeeper, app.StakingKeeper,
    app.AccountKeeper, app.interfaceRegistry,
))

// Ante chain:
anteHandler, err := ante.NewAnteHandler(ante.HandlerOptions{
    // ...
    ExtensionOptions: []sdk.AnteDecorator{ poaante.NewPoaDecorator() },
})
```
