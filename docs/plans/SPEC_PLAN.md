# POA Module — Quint Specification Plan

The goal of the Quint spec is to give a tool-checkable, high-level model of the POA module state machine that (a) documents intended behavior for integrators, (b) is run under `quint run` with randomized execution to find invariant violations, and (c) can be checked exhaustively on small state bounds with `quint verify` (Apalache backend).

## 1. Files

```
spec/
├── README.md              # what/why/how + reproduction
├── poa_types.qnt          # validator, authority, params record types
├── poa_state.qnt          # module state (validators map, module bank, etc.)
├── poa.qnt                # actions (step, handle_add, handle_remove, ante)
├── poa_invariants.qnt     # safety + liveness properties
└── poa_temporal.qnt       # LTL properties (eventual removal, no resurrection)
```

## 2. State model (sketch)

```quint
module poa_types {
  type Addr = str
  type ValStatus = Bonded | Unbonding | Unbonded | Removed
  type Coin = { denom: str, amount: int }
  type Validator = {
    operator: Addr,
    pubkey: str,
    tokens: int,          // bond-denom units
    status: ValStatus,
    unbondingEntries: List[int],  // balances pending slash
  }
  type Params = { maxValidators: int, bondDenom: str }
}
```

```quint
module poa_state {
  import poa_types.*

  var authority: Addr
  var params: Params
  var validators: Addr -> Validator         // from x/staking
  var delegations: (Addr, Addr) -> int      // (delegator, validator) -> shares
  var bank: (Addr, str) -> int              // (addr, denom) -> amount
  var bondedPool: int                        // convenience: bank[bondedPool, bondDenom]
  var notBondedPool: int

  // Ghost: last-emitted event for assertion
  var lastEvent: str
}
```

## 3. Actions

```quint
action handle_add_validator(signer: Addr, target: Addr, pubkey: str): bool = all {
  // Guard (all must hold)
  signer == authority,
  target.notIn(validators.keys()),
  size(validators.keys()) < params.maxValidators,
  bank(target, params.bondDenom) == 0,
  not(exists d in delegations.keys(): d._1 == target and delegations.get(d) > 0 and validators.get(d._2).tokens > 0),

  // Effects
  bank' = bank.set((target, params.bondDenom), DefaultPowerReduction),
  validators' = validators.put(target, {
    operator: target, pubkey: pubkey, tokens: DefaultPowerReduction,
    status: Bonded, unbondingEntries: List(),
  }),
  bondedPool' = bondedPool + DefaultPowerReduction,
  notBondedPool' = notBondedPool,
  lastEvent' = "add_validator:" + target,
  params' = params, authority' = authority,
  delegations' = delegations.put((target, target), DefaultPowerReduction),
}

action handle_remove_validator(signer: Addr, target: Addr): bool = all {
  signer == authority,
  target.in(validators.keys()),

  val v = validators.get(target)
  val burnFrom = if (v.status == Bonded) "bondedPool" else "notBondedPool"
  val burnAmount = v.tokens + sumList(v.unbondingEntries)

  validators' = validators.put(target, { ...v, tokens: 0, unbondingEntries: List(), status: Removed }),
  bondedPool'    = if (burnFrom == "bondedPool")    bondedPool - burnAmount    else bondedPool,
  notBondedPool' = if (burnFrom == "notBondedPool") notBondedPool - burnAmount else notBondedPool,
  bank' = bank,
  lastEvent' = "remove_validator:" + target,
  params' = params, authority' = authority,
  delegations' = delegations.filter(k, v | k._1 != target and k._2 != target),
}

action ante_block(msgType: str): bool =
  not(msgType.in(Set("MsgDelegate", "MsgUndelegate", "MsgBeginRedelegate", "MsgCancelUnbondingDelegation")))

action step = any {
  nondet s = oneOf(allAddrs) in
  nondet t = oneOf(allAddrs) in
  nondet pk = oneOf(allPubkeys) in
  handle_add_validator(s, t, pk),

  nondet s = oneOf(allAddrs) in
  nondet t = oneOf(allAddrs) in
  handle_remove_validator(s, t),

  all { // no-op tick
    lastEvent' = "noop",
    // unchanged primes for everything else
  }
}
```

## 4. Safety invariants (run under `quint run --invariant`)

| Name                         | Quint predicate (informal)                                                  |
|------------------------------|-----------------------------------------------------------------------------|
| `authority_immutable`        | `authority == Init.authority` (authority cannot change via Msg handlers)    |
| `only_authority_adds`        | Every `lastEvent` starting with `"add_validator"` implies last signer was `authority` |
| `only_authority_removes`     | Same for remove                                                             |
| `bond_denom_conserved`       | For each non-initial step: `Δ(bondedPool+notBondedPool+Σbank[_,bondDenom])` equals `+DefaultPowerReduction` on add and `-(burnAmount)` on remove |
| `max_validators_respected`   | `size(validators) ≤ params.maxValidators`                                   |
| `removed_validator_has_zero_tokens` | `∀v: v.status==Removed ⇒ v.tokens==0 ∧ v.unbondingEntries==[]`       |
| `ante_blocks_user_staking`   | Any `MsgDelegate|MsgUndelegate|MsgBeginRedelegate|MsgCancel…` from non-authority fails ante |
| `no_double_add`              | `∀a: add(a); add(a)` is impossible (second fails)                           |
| `module_minter_burner`       | `poa` module has both Minter and Burner perms (asserted via config, not step) |

## 5. Temporal properties (LTL, `quint verify`)

| Name                         | Informal                                                                    |
|------------------------------|-----------------------------------------------------------------------------|
| `eventually_removable`       | `□ (∃v. v∈validators) ⇒ ◇ (∃v'. v'∉validators)` — authority can always remove |
| `no_resurrection`            | `□ (v.status==Removed) ⇒ □ (v.status==Removed ∨ newPubkey(v))`              |
| `supply_eventually_reducible`| `□ authority_removes_all ⇒ ◇ (bondedPool+notBondedPool==0)`                 |

`no_resurrection` formalizes a subtle invariant the current Go code *doesn't enforce*: nothing prevents re-adding a previously-removed address with a new pubkey. The spec documents this as intended (it is), but a toggleable variant `no_resurrection_strict` can be tested by adding a `removed` set to state.

## 6. Bounded-model check (Apalache)

Run exhaustive verification at:
- 3 addresses, 2 pubkeys, maxValidators=2, trace length 6.
- 4 addresses, 3 pubkeys, maxValidators=3, trace length 8.

Command: `quint verify --backend apalache --max-steps 8 --invariant=all_safety spec/poa.qnt`.

Target runtime <5 min in CI. Large-bound exhaustive checks run nightly only.

## 7. Counterexample replay into Go tests

When `quint run` finds a violation, the generated trace (`violation.itf.json`) is mechanically translated to a Go table-driven test case in `keeper/quint_replay_test.go`:

```go
func TestQuintReplay_CE_001(t *testing.T) {
    steps := loadITF(t, "testdata/ce_001.itf.json")
    k, ctx := setupPoaKeeper(t, /* ... */)
    for _, s := range steps {
        switch s.Action {
        case "handle_add_validator": /* ... */
        case "handle_remove_validator": /* ... */
        }
    }
    // Assert the final Go state matches the Quint-predicted final state
}
```

This turns Quint counterexamples into regression tests that will keep failing until fixed in both the model and the code.

## 8. CI integration

`.github/workflows/quint.yml`:

```yaml
name: quint
on: [push, pull_request]
jobs:
  spec:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with: { node-version: 20 }
      - run: npm i -g @informalsystems/quint
      - run: quint typecheck spec/poa.qnt
      - run: quint run --invariant=allSafetyInvariants --max-samples=5000 --max-steps=20 spec/poa.qnt
```

Nightly job adds Apalache:

```yaml
  verify:
    runs-on: ubuntu-latest
    steps:
      - uses: informalsystems/apalache-action@v1
      - run: quint verify --backend apalache --max-steps 8 spec/poa.qnt
```

## 9. Deliverables checklist

- [ ] `spec/README.md` explains how to run `quint run`, `quint verify`, replay CEs.
- [ ] `spec/poa.qnt` passes `quint typecheck`.
- [ ] `quint run --invariant=allSafetyInvariants --max-samples=10000` green.
- [ ] `quint verify` bounded run green.
- [ ] At least one *intentional* mutation test: break `only_authority_adds` in the Go code, run `quint` → CE found, fix → green. Captured in `docs/spec/mutation_log.md`.
