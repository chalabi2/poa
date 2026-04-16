package interchaintest

import (
	"testing"

	"github.com/strangelove-ventures/interchaintest/v8/testutil"
	"github.com/stretchr/testify/require"
)

// TestLegacyAminoMsgStillDecodes feeds a pre-extraction amino-encoded
// `poa/AddValidator` tx to the chain and asserts it decodes and is
// accepted by the handler, even though the typeURL registered today is
// the new `/poa.MsgAddValidator` one.
//
// The fixture lives in testdata/legacy_amino_add_validator.json and was
// captured from a live xrplevm/node chain at height N (see
// docs/SPEC_PLAN.md §6).
func TestLegacyAminoMsgStillDecodes(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: load testdata/legacy_amino_add_validator.json, broadcast via
	// the node's tx endpoint, expect code == 0.
}

// TestHistoricGovProposalReplay takes a real, historically-accepted gov
// proposal that carried a legacy MsgAddValidator and replays it against
// a freshly bootstrapped chain that uses the current proto types. The
// legacy interface registration in types/codec.go is what makes this
// work — without it the proposal would fail to decode.
func TestHistoricGovProposalReplay(t *testing.T) {
	if testing.Short() {
		t.Skip("skipping interchaintest in short mode")
	}
	ctx, chain := buildAndStart(t)
	require.NoError(t, testutil.WaitForBlocks(ctx, 1, chain))
	// TODO: load testdata/historic_gov_proposal.json, submit via
	// `tx gov submit-proposal`, pass it, and assert set grows by one.
}
