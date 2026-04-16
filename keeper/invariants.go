package keeper

import (
	"fmt"

	sdkmath "cosmossdk.io/math"
	sdk "github.com/cosmos/cosmos-sdk/types"

	"github.com/chalabi2/poa/types"
)

// RegisterInvariants registers all POA-module invariants with the supplied
// registry. These mirror the Quint specification under `spec/`:
//
//   - validator-tokens-non-negative — every validator's token amount is
//     non-negative. A negative value would indicate a burn-accounting
//     underflow in ExecuteRemoveValidator.
//   - max-validators-respected — |validators| <= staking.Params.MaxValidators.
//     POA's handler enforces this pre-mint; the invariant is a belt-and-
//     braces check against concurrent staking params mutation.
//   - authority-set — a non-empty authority string is stored. An empty
//     authority means no-one can add or remove validators, which would
//     silently freeze the set; we'd rather surface it loudly.
//
// The bond-denom conservation and "removed-validator has zero tokens"
// invariants from the Quint spec are covered by unit tests
// (`keeper/msg_server_*_test.go`) rather than as chain-level invariants
// because they require observing a *transition*, not a single state.
func RegisterInvariants(ir sdk.InvariantRegistry, k Keeper) {
	ir.RegisterRoute(types.ModuleName, "validator-tokens-non-negative",
		ValidatorTokensNonNegativeInvariant(k))
	ir.RegisterRoute(types.ModuleName, "max-validators-respected",
		MaxValidatorsRespectedInvariant(k))
	ir.RegisterRoute(types.ModuleName, "authority-set",
		AuthoritySetInvariant(k))
}

// AllInvariants runs every POA invariant in turn. Convenient for ad-hoc
// crisis-module style checks during tests.
func AllInvariants(k Keeper) sdk.Invariant {
	return func(ctx sdk.Context) (string, bool) {
		if msg, broken := ValidatorTokensNonNegativeInvariant(k)(ctx); broken {
			return msg, broken
		}
		if msg, broken := MaxValidatorsRespectedInvariant(k)(ctx); broken {
			return msg, broken
		}
		return AuthoritySetInvariant(k)(ctx)
	}
}

// ValidatorTokensNonNegativeInvariant — every validator's token count is
// non-negative. Logically implied by sdkmath.Int's own invariants, but
// we assert it here as a canary: if it ever fires we know the staking
// keeper's bookkeeping has been corrupted under us.
func ValidatorTokensNonNegativeInvariant(k Keeper) sdk.Invariant {
	return func(ctx sdk.Context) (string, bool) {
		vals, err := k.sk.GetAllValidators(ctx)
		if err != nil {
			return sdk.FormatInvariant(types.ModuleName,
				"validator-tokens-non-negative",
				fmt.Sprintf("failed to read validators: %v", err)), true
		}

		zero := sdkmath.ZeroInt()
		for _, v := range vals {
			if v.Tokens.LT(zero) {
				return sdk.FormatInvariant(types.ModuleName,
					"validator-tokens-non-negative",
					fmt.Sprintf("validator %s has negative tokens: %s",
						v.OperatorAddress, v.Tokens.String())), true
			}
		}
		return sdk.FormatInvariant(types.ModuleName,
			"validator-tokens-non-negative", ""), false
	}
}

// MaxValidatorsRespectedInvariant — |validators| <= staking.MaxValidators.
// POA enforces this in ExecuteAddValidator before minting; this invariant
// catches drift if staking params are changed via governance under us.
func MaxValidatorsRespectedInvariant(k Keeper) sdk.Invariant {
	return func(ctx sdk.Context) (string, bool) {
		params, err := k.sk.GetParams(ctx)
		if err != nil {
			return sdk.FormatInvariant(types.ModuleName,
				"max-validators-respected",
				fmt.Sprintf("failed to read staking params: %v", err)), true
		}

		vals, err := k.sk.GetAllValidators(ctx)
		if err != nil {
			return sdk.FormatInvariant(types.ModuleName,
				"max-validators-respected",
				fmt.Sprintf("failed to read validators: %v", err)), true
		}

		//nolint:gosec // len never exceeds uint32 max in practice
		if uint32(len(vals)) > params.MaxValidators {
			return sdk.FormatInvariant(types.ModuleName,
				"max-validators-respected",
				fmt.Sprintf("validators=%d exceeds MaxValidators=%d",
					len(vals), params.MaxValidators)), true
		}
		return sdk.FormatInvariant(types.ModuleName,
			"max-validators-respected", ""), false
	}
}

// AuthoritySetInvariant — the stored authority string is non-empty. An
// empty authority silently freezes the validator set.
func AuthoritySetInvariant(k Keeper) sdk.Invariant {
	return func(_ sdk.Context) (string, bool) {
		if k.GetAuthority() == "" {
			return sdk.FormatInvariant(types.ModuleName,
				"authority-set",
				"authority is empty — validator set cannot be mutated"), true
		}
		return sdk.FormatInvariant(types.ModuleName,
			"authority-set", ""), false
	}
}
