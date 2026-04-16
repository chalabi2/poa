# Interchaintest fixtures

Historical transactions and gov proposals captured from live chains,
used by `compat_test.go` to prove that the extracted module decodes and
accepts wire-level blobs produced by the in-tree predecessor at
`github.com/xrplevm/node/v10/x/poa`.

| File                                | Origin                              | Referenced by                      |
|-------------------------------------|-------------------------------------|------------------------------------|
| `legacy_amino_add_validator.json`   | xrplevm mainnet, height TBD         | `TestLegacyAminoMsgStillDecodes`   |
| `historic_gov_proposal.json`        | xrplevm mainnet gov proposal TBD    | `TestHistoricGovProposalReplay`    |

Fixtures are captured with:
```bash
xrplevmd query tx <hash> -o json > legacy_amino_add_validator.json
```
