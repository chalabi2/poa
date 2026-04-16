# Messages

The module exposes two message types. Both can only be executed by the
configured authority; any other signer is rejected at the ante layer.

## `MsgAddValidator`

```proto
message MsgAddValidator {
  option (cosmos.msg.v1.signer) = "sender";

  string sender       = 1;
  string pubkey       = 2;  // base64-encoded secp256k1/ed25519 consensus key
  string moniker      = 3;
  string operator     = 4;  // validator operator bech32
  string commission_rate         = 5;  // sdk.Dec
  string commission_max_rate     = 6;  // sdk.Dec
  string commission_max_change_rate = 7;  // sdk.Dec
  string min_self_delegation     = 8;  // sdk.Int (ignored by handler; preserved for wire compat)
}
```

### Semantics

1. Handler validates `sender == params.authority`.
2. Handler checks that `operator` is not already in the validator set.
3. Handler checks `|active validators| < params.max_validators`.
4. Handler calls `BankKeeper.MintCoins(ctx, ModuleName, DefaultPowerReduction)`
   into the `poa` module account.
5. Handler calls `StakingKeeper.CreateValidator` with the minted coins
   as the initial self-delegation.
6. Handler emits `EventAddValidator` (see `04_events.md`).

### Amino / legacy wire compatibility

- Current typeURL: `/poa.MsgAddValidator`
- Legacy typeURL: `/packages.blockchain.poa.MsgAddValidator` (xrplevm
  historic)
- Amino concrete name: `poa/AddValidator` (preserved)

Both the legacy and current typeURLs are registered on the interface
registry so historical transactions decode correctly on chains that
upgrade from the in-tree predecessor. See `types/codec.go`.

## `MsgRemoveValidator`

```proto
message MsgRemoveValidator {
  option (cosmos.msg.v1.signer) = "sender";

  string sender        = 1;
  string validator     = 2;  // validator operator bech32
}
```

### Semantics

1. Handler validates `sender == params.authority`.
2. Handler looks up the validator by operator address; returns
   `ErrValidatorNotFound` if absent.
3. Handler queues all of the validator's existing unbonding entries
   for immediate withdrawal back to the not-bonded pool.
4. Handler calls `StakingKeeper.Undelegate` for the full token amount.
5. Handler calls `BankKeeper.BurnCoins` for
   `validator.tokens + sum(unbonding_entries.amount)`.
6. Handler updates the validator's status to `Removed` with zero
   tokens, zero unbonding entries.
7. Handler emits `EventRemoveValidator`.

### Amino / legacy wire compatibility

- Current typeURL: `/poa.MsgRemoveValidator`
- Legacy typeURL: `/packages.blockchain.poa.MsgRemoveValidator`
- Amino concrete name: `poa/RemoveValidator` (preserved)
