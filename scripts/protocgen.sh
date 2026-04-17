#!/usr/bin/env bash
# Generate *.pb.go files for the poa module.
#
# Run inside the Cosmos proto-builder image:
#   docker run --rm -v $(pwd):/workspace --workdir /workspace \
#     ghcr.io/cosmos/proto-builder:0.13.1 \
#     sh ./scripts/protocgen.sh
set -eo pipefail

echo "Generating gogo proto code"
cd proto
# We generate from proto/poa/ — the `package poa;` wire format inherited
# from github.com/xrplevm/node/v10/x/poa.
PROTO_ROOTS=("poa")
for root in "${PROTO_ROOTS[@]}"; do
  for file in $(find "./$root" -name '*.proto'); do
    if grep "option go_package" "$file" &> /dev/null ; then
      buf generate --template buf.gen.gogo.yaml "$file"
    fi
  done
done
cd ..

# Move generated files into the right Go package directory.
if [ -d proto/github.com/chalabi2/poa ]; then
  cp -r proto/github.com/chalabi2/poa/* ./
  rm -rf proto/github.com
fi

echo "Proto generation complete."
