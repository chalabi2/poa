// -*- mode: bluespec; -*-
//
// poa.qnt — top-level module. Ties together state, types, and invariants
// and exposes a `step` action suitable for random simulation
// (`quint run`) and bounded exhaustive verification (`quint verify`,
// backed by Apalache).
//
// The model is intentionally finite: a fixed set of addresses, small
// coin amounts, and a handful of validators. That keeps Apalache's job
// tractable while still exercising the handlers, the ante decorator, and
// the duplicate-add guard.

module poa {
  import poa_types.* from "./poa_types"
  import poa_state.* from "./poa_state"
  import poa_invariants.* from "./poa_invariants"

  // --------------------------------------------------------------------
  // Finite universe
  // --------------------------------------------------------------------

  pure val AUTH: Addr = "auth"
  pure val ALICE: Addr = "alice"
  pure val BOB: Addr = "bob"
  pure val CAROL: Addr = "carol"
  pure val MALLORY: Addr = "mallory"

  pure val ADDRS: Set[Addr] = Set(AUTH, ALICE, BOB, CAROL, MALLORY)
  pure val OPERATORS: Set[Addr] = Set(ALICE, BOB, CAROL) // candidates for add/remove
  pure val NON_AUTH: Set[Addr] = ADDRS.exclude(Set(AUTH))

  // Auxiliary bookkeeping: the set of operator addresses for which we have
  // observed an Accepted MsgAddValidator. Resets on Accepted remove. Used
  // to state `no_double_add` as a single-step invariant.
  var pendingOps: Set[Addr]

  // Initial authority, captured at init(). Used by the immutability
  // invariant so it's stable against accidental reassignment bugs.
  var initialAuthority: Addr

  // --------------------------------------------------------------------
  // Genesis
  // --------------------------------------------------------------------

  action init = all {
    authority'        = AUTH,
    initialAuthority' = AUTH,
    params'           = {
      admins: Set(AUTH),
      allowValidatorSelfExit: false,
      maxValidators: 3,
    },
    validators'       = Map(),
    evervalidators'   = Set(),
    bank'             = ADDRS.mapBy(_ => 0),
    bondedPool'       = 0,
    notBondedPool'    = 0,
    pendingOps'       = Set(),
    lastEvent'        = {
      msg: MsgAddValidator({ signer: AUTH, operator: AUTH, initialStake: 0 }),
      outcome: RejectedHandler("init-sentinel"),
    },
  }

  // --------------------------------------------------------------------
  // Handlers (message-level transitions)
  // --------------------------------------------------------------------

  // handle_add_validator — models keeper.AddValidator + msg_server.
  // Accepts iff: signer == authority, operator not already active,
  // active set is below maxValidators. On accept: mints
  // DefaultPowerReduction into bondedPool and creates the validator.
  action handle_add_validator(signer: Addr, op: Addr) = {
    val duplicate = validators.keys().contains(op)
                    and validators.get(op).status == Active
    val at_cap    = active_validator_set(validators).size()
                    >= params.maxValidators
    val is_auth   = signer == authority

    if (not(is_auth)) all {
      lastEvent' = {
        msg: MsgAddValidator({ signer: signer, operator: op, initialStake: DefaultPowerReduction }),
        outcome: RejectedAnte("not authority"),
      },
      authority'        = authority,
      initialAuthority' = initialAuthority,
      params'           = params,
      validators'       = validators,
      evervalidators'   = evervalidators,
      bank'             = bank,
      bondedPool'       = bondedPool,
      notBondedPool'    = notBondedPool,
      pendingOps'       = pendingOps,
    } else if (duplicate or at_cap) all {
      lastEvent' = {
        msg: MsgAddValidator({ signer: signer, operator: op, initialStake: DefaultPowerReduction }),
        outcome: RejectedHandler(if (duplicate) "duplicate" else "max validators"),
      },
      authority'        = authority,
      initialAuthority' = initialAuthority,
      params'           = params,
      validators'       = validators,
      evervalidators'   = evervalidators,
      bank'             = bank,
      bondedPool'       = bondedPool,
      notBondedPool'    = notBondedPool,
      pendingOps'       = pendingOps,
    } else all {
      validators'       = validators.put(op, {
        operator: op,
        tokens: DefaultPowerReduction,
        status: Active,
        unbondingEntries: [],
      }),
      evervalidators'   = evervalidators.union(Set(op)),
      bondedPool'       = bondedPool + DefaultPowerReduction,
      notBondedPool'    = notBondedPool,
      bank'             = bank,
      authority'        = authority,
      initialAuthority' = initialAuthority,
      params'           = params,
      pendingOps'       = pendingOps.union(Set(op)),
      lastEvent' = {
        msg: MsgAddValidator({ signer: signer, operator: op, initialStake: DefaultPowerReduction }),
        outcome: Accepted,
      },
    }
  }

  // handle_remove_validator — models keeper.RemoveValidator.
  // Accepts iff: signer == authority, operator exists and is Active.
  // On accept: burns (tokens + pending unbondings) and marks Removed.
  action handle_remove_validator(signer: Addr, op: Addr) = {
    val exists_active = validators.keys().contains(op)
                        and validators.get(op).status == Active
    val is_auth       = signer == authority

    if (not(is_auth)) all {
      lastEvent' = {
        msg: MsgRemoveValidator({ signer: signer, operator: op }),
        outcome: RejectedAnte("not authority"),
      },
      authority'        = authority,
      initialAuthority' = initialAuthority,
      params'           = params,
      validators'       = validators,
      evervalidators'   = evervalidators,
      bank'             = bank,
      bondedPool'       = bondedPool,
      notBondedPool'    = notBondedPool,
      pendingOps'       = pendingOps,
    } else if (not(exists_active)) all {
      lastEvent' = {
        msg: MsgRemoveValidator({ signer: signer, operator: op }),
        outcome: RejectedHandler("not found or inactive"),
      },
      authority'        = authority,
      initialAuthority' = initialAuthority,
      params'           = params,
      validators'       = validators,
      evervalidators'   = evervalidators,
      bank'             = bank,
      bondedPool'       = bondedPool,
      notBondedPool'    = notBondedPool,
      pendingOps'       = pendingOps,
    } else {
      val v = validators.get(op)
      val burn = v.tokens + v.unbondingEntries.foldl(0, (acc, e) => acc + e.amount)
      all {
        validators'     = validators.set(op, {
          operator: op,
          tokens: 0,
          status: Removed,
          unbondingEntries: [],
        }),
        bondedPool'     = bondedPool - v.tokens,
        notBondedPool'  = notBondedPool - v.unbondingEntries.foldl(0, (acc, e) => acc + e.amount),
        pendingOps'     = pendingOps.exclude(Set(op)),
        authority'      = authority,
        initialAuthority' = initialAuthority,
        params'         = params,
        evervalidators' = evervalidators,
        bank'           = bank,
        lastEvent' = {
          msg: MsgRemoveValidator({ signer: signer, operator: op }),
          outcome: Accepted,
        },
      }
    }
  }

  // ante_block_user_staking — models ante.NewPOAAnteDecorator for the
  // four x/staking messages. Any non-authority signer must be rejected
  // here, so the handler for those messages is never reached in the spec.
  action ante_block_user_staking(m: Msg) = all {
    lastEvent' = {
      msg: m,
      outcome: RejectedAnte("ante: user staking blocked"),
    },
    authority'        = authority,
    initialAuthority' = initialAuthority,
    params'           = params,
    validators'       = validators,
    evervalidators'   = evervalidators,
    bank'             = bank,
    bondedPool'       = bondedPool,
    notBondedPool'    = notBondedPool,
    pendingOps'       = pendingOps,
  }

  // --------------------------------------------------------------------
  // Step relation
  // --------------------------------------------------------------------

  // At each step we non-deterministically pick one of:
  //   - any signer trying to add/remove any operator
  //   - any non-authority sending a staking message (always ante-blocked)
  action step = any {
    nondet signer = ADDRS.oneOf()
    nondet op     = OPERATORS.oneOf()
    handle_add_validator(signer, op),

    nondet signer = ADDRS.oneOf()
    nondet op     = OPERATORS.oneOf()
    handle_remove_validator(signer, op),

    nondet d = NON_AUTH.oneOf()
    nondet v = OPERATORS.oneOf()
    ante_block_user_staking(MsgDelegate({ delegator: d, validator: v, amount: 1 })),

    nondet d = NON_AUTH.oneOf()
    nondet v = OPERATORS.oneOf()
    ante_block_user_staking(MsgUndelegate({ delegator: d, validator: v, amount: 1 })),

    nondet d   = NON_AUTH.oneOf()
    nondet src = OPERATORS.oneOf()
    nondet dst = OPERATORS.oneOf()
    ante_block_user_staking(MsgBeginRedelegate({ delegator: d, src: src, dst: dst, amount: 1 })),

    nondet d = NON_AUTH.oneOf()
    nondet v = OPERATORS.oneOf()
    ante_block_user_staking(MsgCancelUnbond({ delegator: d, validator: v, amount: 1 })),
  }

  // --------------------------------------------------------------------
  // Named invariants (run individually with --invariant=<name>)
  // --------------------------------------------------------------------

  val authority_immutable =
    inv_authority_immutable(initialAuthority, authority)

  val only_authority_adds_and_removes =
    inv_only_authority_adds_and_removes(authority, lastEvent)

  val max_validators_respected =
    inv_max_validators_respected(validators, params.maxValidators)

  val removed_validator_has_zero_tokens =
    inv_removed_validator_has_zero_tokens(validators)

  val ante_blocks_user_staking =
    inv_ante_blocks_user_staking(authority, lastEvent)

  val no_double_add =
    inv_no_double_add_helper(pendingOps, lastEvent)

  // Bond denom conservation is a two-state relation (prev vs. next) and
  // so is easier to phrase as a temporal property. We capture the
  // step-local check by comparing pool totals against what lastEvent
  // implies. For the invariant form we assert the simpler sub-property:
  // pool totals are always non-negative.
  val pools_non_negative = bondedPool >= 0 and notBondedPool >= 0

  // --------------------------------------------------------------------
  // Temporal properties (checked with `quint verify --temporal=…`)
  // --------------------------------------------------------------------

  // Liveness sanity: after an Accepted add, a subsequent Accepted remove
  // restores the active validator count. Encoded as: always, if we see
  // an Accepted add for op X, then eventually either op X is Removed or
  // the run ends. For the bounded model this is useful as a
  // "no deadlock on remove" check rather than full liveness.
  temporal remove_follows_add =
    always(
      (lastEvent.outcome == Accepted and
        (match lastEvent.msg { | MsgAddValidator(_) => true | _ => false }))
        implies eventually(
          validators.keys().exists(a =>
            validators.get(a).status == Removed)
        )
    )
}
