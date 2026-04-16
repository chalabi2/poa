module github.com/chalabi2/poa

go 1.23

// This module targets the Cosmos SDK v0.53.x line by default.
// For the v0.54.x line see branch release/v0.54.x.

require (
	cosmossdk.io/core v0.12.0
	cosmossdk.io/errors v1.0.2
	cosmossdk.io/log v1.6.1
	cosmossdk.io/math v1.5.3
	cosmossdk.io/store v1.1.2
	github.com/cometbft/cometbft v0.38.21
	github.com/cosmos/cosmos-proto v1.0.0-beta.5
	github.com/cosmos/cosmos-sdk v0.53.6
	github.com/cosmos/gogoproto v1.7.2
	github.com/golang/mock v1.6.0
	github.com/grpc-ecosystem/grpc-gateway v1.16.0
	github.com/stretchr/testify v1.11.1
	google.golang.org/grpc v1.75.0
	google.golang.org/protobuf v1.36.10
)
