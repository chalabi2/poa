# Parameters

`poa.Params` is read on nearly every handler invocation; it is kept
deliberately small.

```proto
message Params {
  repeated string admins              = 1;  // bech32 addresses
  bool          allow_validator_self_exit = 2;
  uint32        max_validators        = 3;
}
```

| Field                       | Default   | Description                                             |
|-----------------------------|-----------|---------------------------------------------------------|
| `admins`                    | `[]`      | Historical multi-admin field; populated from the gov module account on modern chains. Preserved for wire compatibility with chains still running pre-extraction binaries. |
| `allow_validator_self_exit` | `false`   | If true, a validator operator can submit `MsgRemoveValidator` to remove themselves. Typically left `false`. |
| `max_validators`            | `100`     | Upper bound on the active validator set size.           |

## Governance

Parameters are mutated via `x/gov` `MsgUpdateParams`. The typeURL is
`/poa.MsgUpdateParams`; the signer is the gov module account, which on
modern chains is also the POA authority.

## Backwards compatibility

Older chains (pre-xrplevm extraction) stored a `Params` proto with a
larger set of fields that have since been removed or renamed. Those
fields were **unset in practice** (they shipped as defaults and were
never configured), so the modern proto drops them and the module
upgrade still decodes historical state cleanly. See
`docs/plans/EXTRACTION_PLAN.md` §6 for the exact field-by-field
accounting.
