// simd is a minimal Cosmos SDK test-chain binary that embeds the POA
// module. It is built into a Docker image and consumed by the
// interchaintest suite in the parent directory.
//
// This file intentionally stays thin: the heavy lifting lives in
// `app.go`. Keep this entry point limited to the root-command wiring
// so that the test binary stays boring and boringly reviewable.

package main

import (
	"os"

	"github.com/cosmos/cosmos-sdk/server"
	svrcmd "github.com/cosmos/cosmos-sdk/server/cmd"
)

func main() {
	rootCmd := NewRootCmd()
	if err := svrcmd.Execute(rootCmd, "", DefaultNodeHome); err != nil {
		switch e := err.(type) {
		case server.ErrorCode:
			os.Exit(e.Code)
		default:
			os.Exit(1)
		}
	}
}
