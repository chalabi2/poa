// -*- mode: bluespec; -*-
//
// poa_types.qnt — common datatypes for the POA state machine.
//
// We keep the types minimal on purpose: just enough to state the safety
// invariants that correspond to the Go unit-and-integration tests. None of
// the runtime numerical edge cases (overflow, sdk.Dec rounding, etc.) are
// modelled here — those are covered by Go property tests (see TEST_PLAN.md
// §3). Quint's job is to nail down the protocol-level behaviour.

module poa_types {

  // --------------------------------------------------------------------
  // Identity and amounts
  // --------------------------------------------------------------------

  // An address is any bech32 blob; at the spec level it's just an opaque
  // string-shaped identifier. We model the address space as a finite set
  // (see poa.qnt#ADDRS) so Apalache can enumerate it.
  type Addr = str

  // Coin is a single-denom balance. The POA module only ever handles the
  // bond denom, so we drop the denom field entirely and carry a bare int.
  // It is always non-negative; the invariants check this explicitly.
  type Coin = int

  // --------------------------------------------------------------------
  // Validators
  // --------------------------------------------------------------------

  // Lifecycle of a validator as modelled in the state machine. We collapse
  // the SDK's Unbonded/Unbonding/Bonded tokens-have-power transitions into
  // a single "Active" state because the POA module does not itself drive
  // those transitions — they are a consequence of EndBlock in x/staking,
  // which this spec treats as an uninterpreted step.
  type ValStatus =
    | Active
    | Removed

  // A single unbonding entry: a coin amount waiting to be returned to the
  // not-bonded pool at some future height.
  type UnbondingEntry = {
    creationHeight: int,
    amount: Coin,
  }

  // A validator as tracked by the POA keeper. `tokens` is the bonded
  // amount; `unbondingEntries` is the queue of in-flight unbondings that
  // still need to be refunded on removal.
  type Validator = {
    operator: Addr,
    tokens: Coin,
    status: ValStatus,
    unbondingEntries: List[UnbondingEntry],
  }

  // --------------------------------------------------------------------
  // Parameters
  // --------------------------------------------------------------------

  // Only the fields the POA keeper actually reads are modelled.
  type Params = {
    admins: Set[Addr],            // historical multi-admin field
    allowValidatorSelfExit: bool, // typically false
    maxValidators: int,
  }

  // --------------------------------------------------------------------
  // Messages
  // --------------------------------------------------------------------

  // The subset of Cosmos SDK messages the spec reasons about. We include
  // the four x/staking messages because the ante decorator has to reject
  // them from non-authority signers.
  type Msg =
    | MsgAddValidator(    { signer: Addr, operator: Addr, initialStake: Coin })
    | MsgRemoveValidator( { signer: Addr, operator: Addr })
    | MsgDelegate(        { delegator: Addr, validator: Addr, amount: Coin })
    | MsgUndelegate(      { delegator: Addr, validator: Addr, amount: Coin })
    | MsgBeginRedelegate( { delegator: Addr, src: Addr, dst: Addr, amount: Coin })
    | MsgCancelUnbond(    { delegator: Addr, validator: Addr, amount: Coin })

  // Outcome of handling a single message. `Accepted` means the handler
  // committed state; `RejectedAnte` means the ante decorator stopped the
  // message before the handler ran; `RejectedHandler` means the handler
  // itself returned an error.
  type Outcome =
    | Accepted
    | RejectedAnte(str)    // reason
    | RejectedHandler(str) // reason

  // A log entry pinned after each step, used by invariants to relate
  // "what we tried" to "what happened".
  type Event = {
    msg: Msg,
    outcome: Outcome,
  }

  // --------------------------------------------------------------------
  // Constants shared with the Go implementation
  // --------------------------------------------------------------------

  // sdk.DefaultPowerReduction = 10^6 µ-tokens per consensus unit. The POA
  // module mints exactly this amount on each AddValidator and burns the
  // validator's full holdings on RemoveValidator. The spec works with
  // whole units — the factor is cosmetic but we keep the constant so that
  // counterexamples are easy to read against the Go source.
  pure val DefaultPowerReduction: int = 1000000
}
