# POA interchaintest suite

End-to-end tests for `github.com/chalabi2/poa`, built on
[`strangelove-ventures/interchaintest`](https://github.com/strangelove-ventures/interchaintest).
The suite spins up a minimal `simd` testchain (see `testsim/simd/`) that
wires in the POA module, then drives it through Docker-backed
multi-validator scenarios.

This directory is its own Go module (`go.mod`) so the rest of the
project can keep a slim dependency graph — interchaintest pulls in
Docker, CometBFT test helpers, Celestia node client, and a lot more.

## Scenarios

| Test                                | What it exercises                                                             |
|-------------------------------------|-------------------------------------------------------------------------------|
| `TestStart`                         | genesis boot with 4 POA validators                                            |
| `TestAddValidator`                  | authority adds a 5th validator; set size grows to 5                           |
| `TestRemoveValidator`               | authority removes a validator; bond denom supply drops by the validator stake |
| `TestGovAuthorityRotation`          | gov proposal rotates params.admins                                            |
| `TestAnteBlocksDelegate`            | any non-authority `MsgDelegate` is rejected at ante                           |
| `TestAnteBlocksUndelegate`          | same, `MsgUndelegate`                                                         |
| `TestAnteBlocksBeginRedelegate`     | same, `MsgBeginRedelegate`                                                    |
| `TestAnteBlocksCancelUnbond`        | same, `MsgCancelUnbondingDelegation`                                          |
| `TestRemoveLastValidator`           | removing the last remaining validator halts block production                  |
| `TestUpgradeFromV053ToV054`         | in-place chain upgrade across SDK minor versions                              |
| `TestRestartPreservesState`         | chain restart preserves validator set and parameters                          |
| `TestLegacyAminoMsgStillDecodes`    | historical `poa/AddValidator` amino-encoded tx still decodes                  |
| `TestHistoricGovProposalReplay`     | replays a real pre-extraction gov proposal blob                               |

## Running

```bash
# From the repo root:
make test-ictest                 # runs the full suite
# Or selectively:
cd interchaintest && go test -run TestAddValidator -v -timeout 30m ./...
```

Requires Docker, Go 1.23+, and at least 4 GiB of free RAM.
