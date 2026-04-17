# Concepts

## What is POA?

POA ("proof of authority") is a Cosmos SDK module that replaces the
open, bonded-delegation-driven validator selection of `x/staking` with
an *authority-gated* validator set. The validator set is mutated only
by a configured authority address — typically the gov module account —
via two messages: `MsgAddValidator` and `MsgRemoveValidator`.

Concretely, the module:

1. Holds its own `x/bank` module account named `poa` and mints/burns the
   bond denom into it on add/remove.
2. Wraps `x/staking` so that the usual `MsgDelegate`,
   `MsgUndelegate`, `MsgBeginRedelegate`, and
   `MsgCancelUnbondingDelegation` paths are **blocked at the ante
   layer** for every signer except the authority. (Staking hooks are
   left intact so slashing, distribution, and rewards still function.)
3. Exposes a small gRPC service for listing validators, reading
   parameters, and querying the authority address.

## When you want POA

- You're running a **permissioned chain** — consortium, appchain,
  private testnet — where validator rotation is a governance decision,
  not a market one.
- You're **bootstrapping a new chain** and want governance to pick the
  first set of validators before opening up to PoS.
- You're running a **roll-up or settlement chain** and want the
  validator set to follow an off-chain decision (e.g. DAO vote, L1
  anchor state), not on-chain bond amounts.

## When you don't want POA

- Your chain is already bonded/PoS and validators compete on self-bond.
  Use vanilla `x/staking`.
- You want delegator economics (restaking, re-delegation, rewards
  routed through delegators). POA's ante blocks those paths entirely.
- You need **proof-of-stake assurances** that mis-behaving validators
  lose money proportional to their own bond. POA validators don't own
  the tokens that back their power — the module account does — so
  slashing economics differ.

## How POA relates to the native Cosmos SDK PoA (v0.54+)

The Cosmos SDK added a native PoA module in v0.54. This module remains
valuable because:

1. **v0.53 chains.** The native module is only available from v0.54; a
   chain that wants to stay on v0.53 (e.g. for ecosystem tooling) has
   no in-tree option.
2. **Strict ante blocking.** This module's ante decorator
   *categorically* refuses `MsgDelegate` et al. from non-authority
   signers. The native module permits delegations but ignores their
   vote-weight contribution. For strict appchains the ante-blocked
   behaviour is often preferred.
3. **Drop-in migration.** Chains that already run
   `github.com/xrplevm/node/v10/x/poa` (or any downstream of the
   Strangelove / XRPL EVM line) can adopt this module without a state
   migration: the KV prefix, module account name, proto package, and
   amino names all match.

## Code lineage

This module is a **direct fork of [Peersyst / XRPL EVM's `x/poa`][xrplevm]** —
the tree that was audited by Informal Systems in February 2025. The XRPL
EVM fork is itself derived from the original
[`strangelove-ventures/poa`][strangelove] module (note the `strangelove.poa.v1`
proto package that still appears in this repo's `proto/` tree).

Strangelove Ventures now recommend consumers pick up the XRPL EVM fork
rather than Strangelove's own tree, and that is what this repo
republishes as a standalone Go module.

[Liftedinit / Manifest Ledger][manifest] is a **sibling consumer**, not
an ancestor of this fork: Manifest imports Strangelove's module as a
Go dependency in its own `go.mod` rather than vendoring a divergent
copy.

See [NOTICE](../../NOTICE) for the full attribution text.

[strangelove]: https://github.com/strangelove-ventures/poa
[xrplevm]: https://github.com/xrplevm/node
[manifest]: https://github.com/liftedinit/manifest-ledger
