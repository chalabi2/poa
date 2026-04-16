// -*- mode: bluespec; -*-
//
// poa_invariants.qnt — reusable safety predicates. Each one is a pure
// function over the module state; the top-level module (poa.qnt) exposes
// them as named invariants so they can be checked individually via
// `quint run --invariant=<name>`.

module poa_invariants {
  import poa_types.* from "./poa_types"
  import poa_state.* from "./poa_state"

  // ----- helpers -------------------------------------------------------

  pure def sum_coins(xs: List[int]): int = {
    xs.foldl(0, (acc, x) => acc + x)
  }

  pure def unbonding_total(v: Validator): int = {
    v.unbondingEntries.foldl(0, (acc, e) => acc + e.amount)
  }

  // ----- invariants ----------------------------------------------------

  // The authority is a spec constant: no reachable transition may replace
  // it. (Params can change through gov, but the authority address is set
  // at genesis and frozen thereafter in our model of the Go keeper.)
  pure def inv_authority_immutable(
    initial_authority: Addr, current_authority: Addr
  ): bool = {
    initial_authority == current_authority
  }

  // Every validator currently present in the set was added by an
  // Accepted MsgAddValidator whose signer == authority. We encode this
  // by checking the last event: if it's an Accepted add, the signer must
  // be the authority.
  pure def inv_only_authority_adds_and_removes(
    authority: Addr, ev: Event
  ): bool = {
    match ev.outcome {
      | Accepted => match ev.msg {
          | MsgAddValidator(a)    => a.signer == authority
          | MsgRemoveValidator(r) => r.signer == authority
          | _                     => true
        }
      | _ => true
    }
  }

  // The total POA-controlled supply after an add is exactly the pre-add
  // supply plus DefaultPowerReduction; after a remove, it is reduced by
  // the validator's tokens + pending unbondings.
  pure def inv_bond_denom_conserved(
    prev_bonded: int, prev_not_bonded: int,
    new_bonded:  int, new_not_bonded:  int,
    ev: Event, removed_total: int
  ): bool = {
    match ev.outcome {
      | Accepted => match ev.msg {
          | MsgAddValidator(_) =>
              (new_bonded + new_not_bonded)
                == (prev_bonded + prev_not_bonded + DefaultPowerReduction)
          | MsgRemoveValidator(_) =>
              (new_bonded + new_not_bonded)
                == (prev_bonded + prev_not_bonded - removed_total)
          | _ => true
        }
      | _ => // on reject, pools must be unchanged
          new_bonded == prev_bonded and new_not_bonded == prev_not_bonded
    }
  }

  // The active validator set never exceeds params.maxValidators.
  pure def inv_max_validators_respected(
    vs: Addr -> Validator, max: int
  ): bool = {
    active_validator_set(vs).size() <= max
  }

  // A validator in Removed status has no tokens and no pending
  // unbondings. This is the post-condition of handleRemoveValidator.
  pure def inv_removed_validator_has_zero_tokens(
    vs: Addr -> Validator
  ): bool = {
    vs.keys().forall(a => {
      val v = vs.get(a)
      v.status == Removed implies
        (v.tokens == 0 and v.unbondingEntries.length() == 0)
    })
  }

  // The ante decorator refuses any staking-style message from a non-
  // authority signer.
  pure def inv_ante_blocks_user_staking(
    authority: Addr, ev: Event
  ): bool = {
    match ev.msg {
      | MsgDelegate(m)        =>
          m.delegator != authority implies ev.outcome != Accepted
      | MsgUndelegate(m)      =>
          m.delegator != authority implies ev.outcome != Accepted
      | MsgBeginRedelegate(m) =>
          m.delegator != authority implies ev.outcome != Accepted
      | MsgCancelUnbond(m)    =>
          m.delegator != authority implies ev.outcome != Accepted
      | _ => true
    }
  }

  // Adding the same operator address twice back-to-back is rejected on
  // the second attempt. We encode this as: if the last message was an
  // Accepted add, a duplicate add must have outcome RejectedHandler.
  //
  // (Stated as an invariant over the pair (prev_accepted_adds, last_event)
  // in poa.qnt#inv_no_double_add.)
  pure def inv_no_double_add_helper(
    accepted_add_ops: Set[Addr], ev: Event
  ): bool = {
    match ev.msg {
      | MsgAddValidator(a) =>
          accepted_add_ops.contains(a.operator) implies ev.outcome != Accepted
      | _ => true
    }
  }
}
