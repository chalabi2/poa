// -*- mode: bluespec; -*-
//
// poa_state.qnt — the state variables that define a run of the POA
// module. Kept in its own module so both poa.qnt (actions) and
// poa_invariants.qnt (predicates) can import the same variable names
// without circularity.

module poa_state {
  import poa_types.* from "./poa_types"

  // The configured authority address. In production this is the gov module
  // account; in tests it's typically a fixed key. The spec pins it at the
  // start of a run and asserts through `authority_immutable` that no
  // reachable transition can change it.
  var authority: Addr

  // Module parameters. Mutable via x/gov, but for the bounded spec we
  // usually initialise-and-freeze so we can focus on message handlers.
  var params: Params

  // Current validator set, keyed by operator address for easy lookup.
  var validators: Addr -> Validator

  // Historical set of all addresses that were ever a validator, so we can
  // assert invariants like `removed_validator_has_zero_tokens` for the
  // addresses currently in `Removed` status.
  var evervalidators: Set[Addr]

  // Bank balances for the bond denom. We only model accounts the POA
  // handlers touch: the bonded pool, the not-bonded pool, and the
  // validator operator accounts.
  var bank: Addr -> Coin

  // Pool totals. The SDK stores these in module accounts; we lift them to
  // top-level variables for readability in counterexamples.
  var bondedPool: Coin
  var notBondedPool: Coin

  // The event log entry produced by the last step. Invariants inspect
  // this to say things like "if the last outcome was Accepted, then
  // bondedPool increased by exactly DefaultPowerReduction".
  var lastEvent: Event

  // Convenience: the complete active validator set as a Set, handy for
  // cardinality invariants.
  pure def active_validator_set(vs: Addr -> Validator): Set[Addr] = {
    vs.keys().filter(a => vs.get(a).status == Active)
  }
}
