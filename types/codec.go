package types

import (
	"github.com/cosmos/cosmos-sdk/codec"
	cdctypes "github.com/cosmos/cosmos-sdk/codec/types"
	sdk "github.com/cosmos/cosmos-sdk/types"
	"github.com/cosmos/cosmos-sdk/types/msgservice"
	govtypes "github.com/cosmos/cosmos-sdk/x/gov/types/v1beta1"

	legacy "github.com/chalabi2/poa/types/legacy"
)

// RegisterCodec registers the module's types with the legacy Amino codec.
// The amino concrete names are preserved from the pre-extraction in-tree
// module so that historical transactions still decode byte-identically.
func RegisterCodec(cdc *codec.LegacyAmino) {
	cdc.RegisterConcrete(&MsgAddValidator{}, "poa/AddValidator", nil)
	cdc.RegisterConcrete(&MsgRemoveValidator{}, "poa/RemoveValidator", nil)
}

// RegisterInterfaces registers the module's interface types and their
// concrete implementations as proto.Messages.
//
// Backwards compatibility: we register the current `poa.Msg*` types AND the
// legacy `packages.blockchain.poa.Msg*` types side-by-side. A chain that
// upgrades from the in-tree module at github.com/xrplevm/node/v10/x/poa will
// have historical gov proposals referencing either type URL; both must
// continue to deserialize. New signers should always use the current
// `/poa.MsgAddValidator` type URL.
func RegisterInterfaces(registry cdctypes.InterfaceRegistry) {
	registry.RegisterImplementations((*sdk.Msg)(nil),
		&MsgAddValidator{},
		&MsgRemoveValidator{},
	)

	registry.RegisterImplementations((*sdk.Msg)(nil),
		&legacy.MsgAddValidator{},
		&legacy.MsgRemoveValidator{},
	)

	registry.RegisterImplementations(
		(*govtypes.Content)(nil),
	)

	msgservice.RegisterMsgServiceDesc(registry, &_Msg_serviceDesc)
}

var (
	Amino     = codec.NewLegacyAmino()
	ModuleCdc = codec.NewProtoCodec(cdctypes.NewInterfaceRegistry())
)
