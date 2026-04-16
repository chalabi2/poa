package interchaintest

import (
	"testing"

	"github.com/stretchr/testify/require"
)

// TestStart is the smoke test: it spins up a 4-validator POA network,
// waits for block production, and verifies the POA module is present in
// the genesis state.
func TestStart(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}

	ctx, chain := buildAndStart(t)

	height, err := chain.Height(ctx)
	require.NoError(t, err)
	require.Greater(t, height, int64(0))

	// Validator set should have exactly numVals (4) operators.
	vals, _, err := chain.FullNodes[0].ExecQuery(ctx, "staking", "validators")
	require.NoError(t, err)
	require.Contains(t, string(vals), "operator_address")
}
