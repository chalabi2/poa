package types

import (
	"github.com/cosmos/cosmos-sdk/codec"
	cdctypes "github.com/cosmos/cosmos-sdk/codec/types"
	sdk "github.com/cosmos/cosmos-sdk/types"
	"github.com/cosmos/cosmos-sdk/types/msgservice"
	govtypes "github.com/cosmos/cosmos-sdk/x/gov/types/v1beta1"
)

// RegisterCodec registers the module's types with the legacy Amino codec.
// The amino concrete names are preserved from the in-tree module at
// github.com/xrplevm/node/v10/x/poa so that historical transactions still
// decode byte-identically.
func RegisterCodec(cdc *codec.LegacyAmino) {
	cdc.RegisterConcrete(&MsgAddValidator{}, "poa/AddValidator", nil)
	cdc.RegisterConcrete(&MsgRemoveValidator{}, "poa/RemoveValidator", nil)
}

// RegisterInterfaces registers the module's interface types and their
// concrete implementations as proto.Messages. Type URLs are `/poa.Msg*`,
// matching the xrplevm/node in-tree module byte-for-byte.
func RegisterInterfaces(registry cdctypes.InterfaceRegistry) {
	registry.RegisterImplementations((*sdk.Msg)(nil),
		&MsgAddValidator{},
		&MsgRemoveValidator{},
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
