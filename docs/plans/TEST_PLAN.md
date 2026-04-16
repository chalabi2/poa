# POA Module — Test Plan

Coverage targets: **≥85% lines, ≥90% branches on `keeper/` and `ante/`**, enforced by `.testcoverage.yml` (Codecov + `vladopajic/go-test-coverage`).

## 1. Test pyramid

```
           interchaintest (8-12 scenarios, minutes)
         /----------------------\
        / integration + simapp    \   (5-10 tests; seconds)
       /---------------------------\
      /   keeper + ante unit tests    \   (target ~80 tests; <5s)
     /-----------------------------------\
    /  types / codec / error / proto     \   (fast)
   /--------------------------------------\
```

## 2. Unit tests — inventory (by file)

### `types/`

| Test                                  | Assertion                                               |
|---------------------------------------|---------------------------------------------------------|
| `TestParams_Validate`                 | `DefaultParams().Validate() == nil`                     |
| `TestGenesisState_Validate`           | Default genesis validates                               |
| `TestGenesisState_Marshal_RoundTrip`  | JSON marshal → unmarshal equals original                |
| `TestMsgAddValidator_ValidateBasic`   | missing pubkey / bad bech32 / zero-length moniker       |
| `TestMsgRemoveValidator_ValidateBasic`| bad bech32 / empty authority                            |
| `TestCodec_RegisterInterfaces`        | MsgAdd/Remove resolvable via registry                   |
| `TestCodec_AminoEncoding`             | Legacy amino `poa/AddValidator` round-trips             |
| `TestEvents_Constants`                | Event/attribute constants unchanged (snapshot)          |

### `keeper/` — expand existing coverage

Already present (keep + tighten):
- `keeper_test.go` (671 lines) — core path tests.
- `msg_server_add_validator_test.go` — happy path + all 4 error branches.
- `msg_server_remove_validator_test.go` — validator/non-validator paths.

Additions needed:

| New test                                              | Scenario                                                       |
|-------------------------------------------------------|----------------------------------------------------------------|
| `TestAddValidator_UnauthorizedSigner`                 | `msg.Authority != k.authority` returns `ErrInvalidSigner`      |
| `TestAddValidator_InvalidBech32`                      | Gibberish validator address                                    |
| `TestAddValidator_MaxValidatorsReached`               | `len(validators) == params.MaxValidators`                      |
| `TestAddValidator_PubkeyNil`                          | Nil `Pubkey` → error (currently panics — treat as bug to fix)  |
| `TestAddValidator_PubkeyWrongType`                    | Any-packed non-PubKey → `ErrInvalidType`                       |
| `TestAddValidator_StakingParamsError`                 | `sk.GetParams` returns error → propagated                      |
| `TestAddValidator_HasBankTokens_AnyNonZeroDenom`      | Non-zero balance in non-bond denom should still allow          |
| `TestAddValidator_HasBondedTokens`                    | Validator exists with tokens → error                           |
| `TestAddValidator_HasDelegatedTokens_IgnoresZeroShares`| Zero-share delegation skipped                                  |
| `TestAddValidator_HasDelegatedTokens_IgnoresDeadVal`  | Delegation to validator with 0 tokens allowed                  |
| `TestAddValidator_HasUnbondingTokens`                 | Unbonding entry with balance → error                           |
| `TestAddValidator_MintFailure`                        | `bk.MintCoins` error propagated, no side-effects               |
| `TestAddValidator_HandlerReturnsError`                | CreateValidator handler error rolls back (via cache ctx)       |
| `TestAddValidator_EmitsEvent`                         | `ctx.EventManager().Events()` contains expected attributes     |
| `TestRemoveValidator_NotAValidator`                   | `ErrAddressIsNotAValidator`                                    |
| `TestRemoveValidator_Bonded_BurnsFromBondedPool`      | Correct module-account debit                                   |
| `TestRemoveValidator_Unbonding_BurnsFromNotBondedPool` | Switch branch                                                 |
| `TestRemoveValidator_Unbonded_BurnsFromNotBondedPool` | Switch branch                                                  |
| `TestRemoveValidator_InvalidStatus_Returns`           | Exercise `default:` branch (simulate via stub)                 |
| `TestRemoveValidator_SlashesUnbondingEntries`         | All entries fully slashed (factor = 1.0)                       |
| `TestRemoveValidator_CallsHooks`                      | `BeforeValidatorModified` + `BeforeValidatorSlashed` called    |
| `TestRemoveValidator_UnbondError`                     | `sk.Unbond` error propagated                                   |
| `TestQuerier_Params_NilRequest`                       | `codes.InvalidArgument`                                        |
| `TestQuerier_Params_ReturnsDefault`                   | After `SetParams(DefaultParams())`                             |
| `TestGenesis_InitExport_RoundTrip`                    | Init → export equal                                            |

### `ante/`

| Test                                                  | Scenario                                                       |
|-------------------------------------------------------|----------------------------------------------------------------|
| `TestPoaDecorator_BlocksMsgDelegate`                  | `MsgDelegate` rejected                                         |
| `TestPoaDecorator_BlocksMsgUndelegate`                | Rejected                                                       |
| `TestPoaDecorator_BlocksMsgBeginRedelegate`           | Rejected                                                       |
| `TestPoaDecorator_BlocksMsgCancelUnbondingDelegation` | Rejected                                                       |
| `TestPoaDecorator_AllowsMsgAddValidator`              | `MsgAddValidator` passes through                               |
| `TestPoaDecorator_AllowsStakingQueryOnly`             | A non-staking Msg mixed with a blocked one still rejects the tx |
| `TestPoaDecorator_PassesThroughNext`                  | Returns `next(ctx, tx, simulate)` result verbatim              |
| `TestPoaDecorator_SimulationMode`                     | `simulate=true` still blocks (current behavior — assert on it) |

### `simulation/`

Keep existing `TestProposalMsgs`; add:

| Test                                  | Scenario                                         |
|---------------------------------------|--------------------------------------------------|
| `TestMsgAddValidator_Simulator`       | Produces valid `MsgAddValidator`                 |
| `TestMsgRemoveValidator_Simulator`    | Produces valid `MsgRemoveValidator`              |

## 3. Integration tests — `simapp`-style

A minimal `testsim/simd/app/app.go` wired up with: `auth`, `bank`, `staking`, `gov`, `params`, `slashing`, `poa`. Tests use `NewSimApp(...)` and drive full `RunMsg` paths:

| Test                                        | What it validates                                                                    |
|---------------------------------------------|--------------------------------------------------------------------------------------|
| `TestGovFlow_AddValidator`                  | Submit gov prop with `MsgAddValidator`, vote, end voting, new validator appears       |
| `TestGovFlow_RemoveValidator`               | Same via `MsgRemoveValidator`                                                         |
| `TestAnte_BlocksOrdinaryDelegate`           | User-signed `MsgDelegate` rejected at ante                                            |
| `TestLegacyTypedURL_StillAccepted`          | Submit `/poa.Msg/AddValidator` gov content — handler still routes it                 |
| `TestStateMigration_FromLegacy`             | Seed genesis with legacy `poa.Params{}` JSON → new module reads it                   |
| `TestInvariant_BondDenomSupplyBalanced`     | Sum of validator.Tokens == bonded-pool balance after add/remove cycles               |

## 4. Invariants

Register as module invariants (currently `RegisterInvariants` is a no-op — upgrade it):

1. **`bond-supply-equals-validator-tokens`** — sum of `validator.Tokens` across `sk.GetAllValidators` equals `bk.GetBalance(bondedPool, bondDenom) + bk.GetBalance(notBondedPool, bondDenom)`.
2. **`authority-nonempty`** — `k.GetAuthority()` is a valid bech32.
3. **`module-account-minter-burner`** — `authtypes.GetModuleAddress(types.ModuleName)` has both permissions.

Tests: `TestInvariant_*` each construct a violating state and assert `invariant(ctx).broken == true`.

## 5. Property tests (go-fuzz-lite / rapid)

- `FuzzMsgAddValidator_ValidateBasic` — random bytes in fields should never panic.
- `FuzzAnte_RandomMsgSet` — build a random tx of N staking-related Msgs, assert decorator decision equals the simple predicate (any blocked → reject).

Run `F=30s` in CI, `F=5m` nightly.

## 6. Interchaintest suite (`interchaintest/`)

Using `github.com/strangelove-ventures/interchaintest/v10` with a custom chain spec that boots the `testsim/simd` binary inside Docker. Each case is a standalone `*_test.go` with `t.Parallel()` where possible.

| Test                                                | Description                                                                                          |
|-----------------------------------------------------|------------------------------------------------------------------------------------------------------|
| `TestE2E_Bootstrap`                                 | Genesis with 1 validator, chain produces blocks, `x/poa` params queryable                            |
| `TestE2E_GovAddValidator_Happy`                     | Prop passes, new validator participates in consensus within 2 blocks of epoch end                    |
| `TestE2E_GovAddValidator_DuplicatePubkey`           | Second add with identical pubkey fails at msg handler, gov prop marked failed                        |
| `TestE2E_GovAddValidator_PreExistingBalance`        | Address has 1 `stake` token already → error `address already has bank tokens`                        |
| `TestE2E_GovAddValidator_MaxReached`                | `staking.Params.MaxValidators` = 3, fourth add fails                                                 |
| `TestE2E_GovRemoveValidator_Happy`                  | Validator removed, does not sign subsequent blocks, bonded-pool balance drops correctly              |
| `TestE2E_GovRemoveValidator_WhileUnbonding`         | Remove during unbonding period, all entries slashed 100%                                              |
| `TestE2E_AnteBlocksUserDelegate`                    | CLI `tx staking delegate` rejected by node                                                            |
| `TestE2E_AnteBlocksUserUndelegate`                  | Same for undelegate                                                                                  |
| `TestE2E_AnteAllowsGovMsgDelegate`                  | MsgDelegate wrapped in a gov MsgExec still succeeds (documents current behavior or change it)        |
| `TestE2E_LegacyProtoURLAccepted`                    | Submit gov with `/poa.Msg/AddValidator` — accepted                                                   |
| `TestE2E_UpgradeFromV0ToV1`                         | Start chain at `v0.x`, halt, swap binary, resume, state intact, new URLs work                         |
| `TestE2E_Genesis_Migration`                         | Boot from real xrplevm genesis export, validate state readable                                        |

Scaffolding notes:
- `testsim/simd` built with `goreleaser`-style static binary, packaged into a test-only Docker image `chalabi2/poa-simd:<sha>`.
- Interchaintest `ChainSpec` uses `ChainName: "poasim"`, `Denom: "upoa"`, `Bech32Prefix: "cosmos"` by default. A second spec sets `ethm` prefix to cover xrplevm compatibility.
- A `docker buildx bake` step in CI builds the image before tests run.

## 7. Coverage reporting

`.testcoverage.yml` (fail-under):

```yaml
profile: cover.out
local-prefixes: github.com/chalabi2/poa
threshold:
  file: 75
  package: 80
  total: 85
override:
  - path: ^types/.*\.pb\.go$
    threshold: 0
  - path: ^testutil/
    threshold: 0
  - path: ^simulation/
    threshold: 60
```

Codecov badge + PR comment required.

## 8. Local dev loop

```make
test:        go test -race -timeout 5m ./...
test-cover:  go test -race -covermode=atomic -coverprofile=cover.out ./...
test-unit:   go test -race -short ./...
test-fuzz:   go test -run=^$$ -fuzz=. -fuzztime=30s ./types/... ./ante/...
test-ictest: cd interchaintest && go test -v -run E2E -timeout 30m ./...
lint:        golangci-lint run
mocks:       ./scripts/mockgen.sh
proto-gen:   ./scripts/protocgen.sh
```

## 9. CI matrix

| Job             | Runs on         | Go    | SDK             | Duration target |
|-----------------|-----------------|-------|------------------|-----------------|
| `unit-0.54`     | ubuntu-latest   | 1.23  | v0.54.x          | <2 min          |
| `unit-0.53`     | ubuntu-latest   | 1.23  | v0.53.x (branch) | <2 min          |
| `lint`          | ubuntu-latest   | 1.23  | v0.54.x          | <1 min          |
| `coverage`      | ubuntu-latest   | 1.23  | v0.54.x          | <3 min          |
| `interchaintest`| ubuntu-22.04    | 1.23  | v0.54.x          | <15 min         |
| `quint`         | ubuntu-latest   | —     | —                | <1 min          |
| `fuzz-nightly`  | ubuntu-latest   | 1.23  | v0.54.x          | 30 min (cron)   |

## 10. Smoke-test acceptance checklist (for v1.0.0)

- [ ] `go build ./...` clean
- [ ] `go test -race ./...` green
- [ ] `golangci-lint run` clean
- [ ] Coverage ≥85% total
- [ ] Interchaintest suite green
- [ ] `quint typecheck spec/poa.qnt` clean
- [ ] `quint run --invariant=safety spec/poa.qnt` no counterexample in 10k steps
- [ ] Legacy proto URL still accepted
- [ ] Genesis round-trip from a real xrplevm/node mainnet export works
