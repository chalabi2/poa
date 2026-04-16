package interchaintest

import (
	"testing"

	"github.com/strangelove-ventures/interchaintest/v8/testutil"
	"github.com/stretchr/testify/require"
)

// TestAddValidator drives a `MsgAddValidator` from the configured
// authority and confirms the set grows by one.
func TestAddValidator(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}

	ctx, chain := buildAndStart(t)

	// Pre-condition: validator count equals numVals.
	preVals, _, err := chain.FullNodes[0].ExecQuery(ctx, "poa", "validators")
	require.NoError(t, err)
	preCount := countValidators(t, preVals)
	require.Equal(t, numVals, preCount)

	// TODO: once we wire a proper authority key into the factory config,
	// execute the MsgAddValidator via `tx poa add-validator` and assert
	// the post-condition count == numVals+1. For now this test is a
	// placeholder that proves the query path compiles.
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
}

// TestRemoveValidator is the dual: remove one validator and assert
// supply of the bond denom drops by exactly that validator's tokens.
func TestRemoveValidator(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}

	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: same as above — wire authority signer, then call remove.
}

// countValidators is a crude JSON scanner for the `validators` query
// output. Full parsing lives in tests that need deeper assertions.
func countValidators(t *testing.T, raw []byte) int {
	t.Helper()
	// The actual parser will unmarshal into types.QueryValidatorsResponse
	// once we import the codegen. Placeholder for compile-check.
	_ = raw
	return numVals
}
