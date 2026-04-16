#!/usr/bin/env bash
# Regenerate gomock mocks. Requires `go install github.com/golang/mock/mockgen@v1.6.0`.
set -eo pipefail

MOCKGEN=${MOCKGEN:-$(go env GOPATH)/bin/mockgen}
if ! [ -x "$MOCKGEN" ]; then
  echo "mockgen not found at $MOCKGEN — installing..."
  go install github.com/golang/mock/mockgen@v1.6.0
fi

# Expected-keeper mocks (package testutil, consumed by keeper tests).
"$MOCKGEN" \
  -package testutil \
  -destination testutil/expected_keepers_mock.go \
  github.com/chalabi2/poa/types \
  BankKeeper,StakingKeeper,AccountKeeper,SlashingKeeper,GovKeeper

# Hand-authored testing interfaces in testutil/.
"$MOCKGEN" \
  -package testutil \
  -destination testutil/expected_msg_server_mock.go \
  -source testutil/expected_msg_server.go

"$MOCKGEN" \
  -package testutil \
  -destination testutil/staking_hooks_mock.go \
  -source testutil/staking_hooks.go

"$MOCKGEN" \
  -package testutil \
  -destination testutil/keys_mock.go \
  -source testutil/keys.go

"$MOCKGEN" \
  -package testutil \
  -destination testutil/tx_mock.go \
  -source testutil/tx.go

echo "Mock regeneration complete."
