// cmd.go — root cobra command for the simd test-chain binary.
//
// Kept deliberately thin. The app construction is in app.go; this file
// only stitches together the subcommands the interchaintest harness
// needs.

package main

import (
	"os"
	"path/filepath"

	"github.com/spf13/cobra"

	"github.com/cosmos/cosmos-sdk/client"
	"github.com/cosmos/cosmos-sdk/client/config"
	"github.com/cosmos/cosmos-sdk/client/debug"
	"github.com/cosmos/cosmos-sdk/client/flags"
	"github.com/cosmos/cosmos-sdk/client/keys"
	"github.com/cosmos/cosmos-sdk/client/rpc"
	"github.com/cosmos/cosmos-sdk/server"
	servertypes "github.com/cosmos/cosmos-sdk/server/types"
	"github.com/cosmos/cosmos-sdk/version"
	"github.com/cosmos/cosmos-sdk/x/genutil"
	genutilcli "github.com/cosmos/cosmos-sdk/x/genutil/client/cli"
)

// DefaultNodeHome is the default data directory for the simd binary.
var DefaultNodeHome string

func init() {
	home, err := os.UserHomeDir()
	if err != nil {
		panic(err)
	}
	DefaultNodeHome = filepath.Join(home, ".simd")
}

// NewRootCmd wires the cobra tree that `main.go` executes.
func NewRootCmd() *cobra.Command {
	initClientCtx := client.Context{}.
		WithHomeDir(DefaultNodeHome).
		WithViper("")

	rootCmd := &cobra.Command{
		Use:   "simd",
		Short: "POA interchaintest simd — minimal test chain with the POA module wired in.",
		PersistentPreRunE: func(cmd *cobra.Command, _ []string) error {
			cmd.SetOut(cmd.OutOrStdout())
			cmd.SetErr(cmd.ErrOrStderr())

			initClientCtx, err := client.ReadPersistentCommandFlags(initClientCtx, cmd.Flags())
			if err != nil {
				return err
			}
			initClientCtx, err = config.ReadFromClientConfig(initClientCtx)
			if err != nil {
				return err
			}
			return client.SetCmdClientContextHandler(initClientCtx, cmd)
		},
	}

	encodingConfig := MakeEncodingConfig()

	rootCmd.AddCommand(
		genutilcli.InitCmd(ModuleBasics, DefaultNodeHome),
		genutilcli.CollectGenTxsCmd(nil, DefaultNodeHome, genutilcli.DefaultMessageValidator, encodingConfig.TxConfig.SigningContext().ValidatorAddressCodec()),
		genutilcli.GenTxCmd(ModuleBasics, encodingConfig.TxConfig, nil, DefaultNodeHome, encodingConfig.TxConfig.SigningContext().ValidatorAddressCodec()),
		genutilcli.ValidateGenesisCmd(ModuleBasics),
		debug.Cmd(),
		rpc.StatusCommand(),
		queryCommand(),
		txCommand(),
		keys.Commands(),
		version.NewVersionCommand(),
	)

	server.AddCommands(
		rootCmd,
		DefaultNodeHome,
		newAppCreator(),
		appExport,
		addModuleInitFlags,
	)

	return rootCmd
}

func addModuleInitFlags(startCmd *cobra.Command) {
	// Intentionally empty: the POA module adds nothing beyond the SDK defaults.
	_ = genutil.DefaultMessageValidator
	_ = flags.FlagHome
	_ = startCmd
}

func queryCommand() *cobra.Command {
	cmd := &cobra.Command{
		Use:   "query",
		Short: "Query data from the node",
	}
	ModuleBasics.AddQueryCommands(cmd)
	cmd.PersistentFlags().String(flags.FlagChainID, "", "chain id")
	return cmd
}

func txCommand() *cobra.Command {
	cmd := &cobra.Command{
		Use:   "tx",
		Short: "Transactions subcommands",
	}
	ModuleBasics.AddTxCommands(cmd)
	return cmd
}

func newAppCreator() servertypes.AppCreator {
	return func(_ servertypes.AppOptions) servertypes.Application {
		return NewSimApp()
	}
}

func appExport(
	_ servertypes.AppOptions,
	_ servertypes.ExportableApp,
	_ string,
	_ bool,
	_ []string,
	_ map[string]string,
) (servertypes.ExportedApp, error) {
	return servertypes.ExportedApp{}, nil
}
