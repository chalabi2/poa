// app.go — minimal *SimApp with the POA module wired in.
//
// This file is intentionally skeletal. Full wiring (upgrade handlers,
// IBC, CosmWasm, etc.) lives in the consumer chain's own `app.go`; the
// test app only needs enough to let interchaintest exercise the POA
// state machine end-to-end. See `docs/spec/07_migration.md` for the
// canonical, production-shaped integration example.

package main

import (
	"github.com/cosmos/cosmos-sdk/baseapp"
	sdkmath "cosmossdk.io/math"

	"github.com/cosmos/cosmos-sdk/codec"
	"github.com/cosmos/cosmos-sdk/types/module"
	"github.com/cosmos/cosmos-sdk/types/module/testutil"

	poamodule "github.com/chalabi2/poa/module"
)

// ModuleBasics is the aggregate of module basics compiled into the test
// chain. Real apps would include auth, bank, staking, gov, slashing,
// etc. here too — they're added in the full app.go that the
// interchaintest run builds via Dockerfile.
var ModuleBasics = module.NewBasicManager(
	poamodule.AppModuleBasic{},
)

// SimApp is the minimal test application.
type SimApp struct {
	*baseapp.BaseApp
	cdc codec.Codec
}

// NewSimApp returns an empty SimApp. The real wiring is completed by
// the `start` command via `simappInit`; for now this placeholder lets
// the image build.
func NewSimApp() *SimApp {
	cfg := MakeEncodingConfig()
	app := &SimApp{
		BaseApp: baseapp.NewBaseApp("simd", nil, cfg.TxConfig.TxDecoder(), baseapp.SetName("simd")),
		cdc:     cfg.Codec,
	}
	return app
}

// MakeEncodingConfig builds the testutil encoding config keyed by the
// POA module basics. This is consumed both by the root cobra command
// and by the chain factory in interchaintest/setup_test.go.
func MakeEncodingConfig() testutil.TestEncodingConfig {
	return testutil.MakeTestEncodingConfig(
		poamodule.AppModuleBasic{},
	)
}

// guard against sdkmath import drift.
var _ = sdkmath.NewInt
