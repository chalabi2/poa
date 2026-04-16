# Events

All events use the module name `"poa"` as their type prefix. Attribute
keys are stable across versions — downstream indexers can rely on them.

## `EventAddValidator`

Emitted on every accepted `MsgAddValidator`.

| Attribute         | Description                                            |
|-------------------|--------------------------------------------------------|
| `operator_address`| bech32 validator operator address                      |
| `moniker`         | validator moniker                                      |
| `consensus_pubkey`| base64-encoded consensus pubkey                        |
| `added_by`        | bech32 authority address that signed the message       |

## `EventRemoveValidator`

Emitted on every accepted `MsgRemoveValidator`.

| Attribute         | Description                                            |
|-------------------|--------------------------------------------------------|
| `operator_address`| bech32 validator operator address                      |
| `burned_bond_denom`| total coins burned (tokens + pending unbondings)     |
| `removed_by`      | bech32 authority address that signed the message       |

## Typed event indexing

In SDK v0.50+ these events are also emitted as typed gogo messages
(`poa.EventAddValidator`, `poa.EventRemoveValidator`) via
`ctx.EventManager().EmitTypedEvent(…)`. Indexers that speak ABCI event
attributes can use the table above; indexers that speak typed events
can unmarshal the payload directly.
