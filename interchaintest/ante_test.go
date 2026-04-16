package interchaintest

import (
	"testing"

	"github.com/strangelove-ventures/interchaintest/v8/testutil"
	"github.com/stretchr/testify/require"
)

// TestAnteBlocksDelegate asserts that a non-authority signer's
// MsgDelegate is rejected at the ante layer and therefore never reaches
// the handler.
func TestAnteBlocksDelegate(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))

	// TODO: craft a MsgDelegate from a non-authority user account and
	// assert the broadcast returns a non-zero code with ErrUnauthorized.
}

// TestAnteBlocksUndelegate mirrors Delegate.
func TestAnteBlocksUndelegate(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: as above.
}

// TestAnteBlocksBeginRedelegate mirrors Delegate.
func TestAnteBlocksBeginRedelegate(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: as above.
}

// TestAnteBlocksCancelUnbond mirrors Delegate.
func TestAnteBlocksCancelUnbond(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: as above.
}
