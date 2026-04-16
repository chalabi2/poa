package interchaintest

import (
	"context"
	"testing"
	"time"

	sdkmath "cosmossdk.io/math"
	"github.com/cosmos/cosmos-sdk/types/module/testutil"

	"github.com/strangelove-ventures/interchaintest/v8"
	"github.com/strangelove-ventures/interchaintest/v8/chain/cosmos"
	"github.com/strangelove-ventures/interchaintest/v8/ibc"
	"github.com/strangelove-ventures/interchaintest/v8/testreporter"
	"github.com/strangelove-ventures/interchaintest/v8/testutil"

	"github.com/stretchr/testify/require"
	"go.uber.org/zap/zaptest"

	poamodule "github.com/chalabi2/poa/module"
)

// chainName used for the in-test simd image tag.
const (
	chainName   = "poa-simd"
	chainImage  = "chalabi2/poa-simd"
	chainTag    = "local"
	chainDenom  = "stake"
	chainBech32 = "cosmos"
	numVals     = 4
	numFullNode = 0
)

// moduleBasics is registered into the simd genesis so POA's genesis
// state serializer is available during test chain boot.
var moduleBasics = testutil.MakeTestEncodingConfig(
	poamodule.AppModuleBasic{},
)

// newPOAChain constructs a cosmos.CosmosChain with the POA module
// compiled into its simd binary.
func newPOAChain(t *testing.T, nValidators, nFullNodes int) *cosmos.CosmosChain {
	t.Helper()

	cfg := ibc.ChainConfig{
		Type:           "cosmos",
		Name:           chainName,
		ChainID:        "poa-simd-1",
		Bin:            "simd",
		Bech32Prefix:   chainBech32,
		Denom:          chainDenom,
		GasPrices:      "0" + chainDenom,
		GasAdjustment:  2.0,
		TrustingPeriod: "336h",
		Images: []ibc.DockerImage{{
			Repository: chainImage,
			Version:    chainTag,
			UidGid:     "1025:1025",
		}},
		EncodingConfig: &moduleBasics,
		ModifyGenesis: cosmos.ModifyGenesis([]cosmos.GenesisKV{
			{
				Key:   "app_state.poa.params.admins",
				Value: []string{"cosmos1poaauth0000000000000000000000000000"},
			},
			{
				Key:   "app_state.poa.params.max_validators",
				Value: numVals + 4,
			},
		}),
	}

	f := interchaintest.NewBuiltinChainFactory(zaptest.NewLogger(t),
		[]*interchaintest.ChainSpec{
			{
				Name:          chainName,
				ChainName:     chainName,
				Version:       chainTag,
				NumValidators: &nValidators,
				NumFullNodes:  &nFullNodes,
				ChainConfig:   cfg,
			},
		},
	)

	chains, err := f.Chains(t.Name())
	require.NoError(t, err)
	return chains[0].(*cosmos.CosmosChain)
}

// buildAndStart builds the test network via interchaintest and returns a
// ready-to-exec chain handle plus a context scoped to the test.
func buildAndStart(t *testing.T) (context.Context, *cosmos.CosmosChain) {
	t.Helper()
	ctx := context.Background()

	chain := newPOAChain(t, numVals, numFullNode)

	ic := interchaintest.NewInterchain().AddChain(chain)
	rep := testreporter.NewNopReporter()
	err := ic.Build(ctx, rep.RelayerExecReporter(t), interchaintest.InterchainBuildOptions{
		TestName:         t.Name(),
		Client:           interchaintest.DockerSetup(t),
		NetworkID:        "poa-ictest",
		BlockDatabaseFile: interchaintest.DefaultBlockDatabaseFilepath(),
		SkipPathCreation: true,
	})
	require.NoError(t, err)
	t.Cleanup(func() { _ = ic.Close() })

	// Wait for one block so the VS is settled.
	require.NoError(t, testutil.WaitForBlocks(ctx, 2, chain))
	return ctx, chain
}

// helpers -------------------------------------------------------------

func seconds(n int) time.Duration { return time.Duration(n) * time.Second }

func mustCoins(amount int64) sdkmath.Int { return sdkmath.NewInt(amount) }
