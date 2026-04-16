module github.com/chalabi2/poa/interchaintest

go 1.23

// This is a dedicated sub-module so the core `github.com/chalabi2/poa`
// module does not pull in interchaintest's heavy dep graph (Docker SDK,
// Celestia node client, etc.) during `go build`.

require (
	github.com/chalabi2/poa v0.0.0
	github.com/cosmos/cosmos-sdk v0.53.6
	github.com/strangelove-ventures/interchaintest/v8 v8.11.0
	github.com/stretchr/testify v1.10.0
)

// Develop against the sibling directory.
replace github.com/chalabi2/poa => ../
