# POA test-chain image — consumed by the interchaintest suite.
#
# Build:
#   docker build -f interchaintest/testsim/simd/Dockerfile \
#                -t chalabi2/poa-simd:local .
# Run tests:
#   make test-ictest

FROM golang:1.23-bookworm AS builder

WORKDIR /src

# Copy module roots for cache-friendly `go mod download`.
COPY go.mod go.sum ./
COPY interchaintest/go.mod interchaintest/go.mod
COPY interchaintest/testsim ./interchaintest/testsim

# Copy the rest of the source.
COPY . .

# Use the interchaintest sub-module to build — it declares
# `replace github.com/chalabi2/poa => ../` so we pick up local edits.
WORKDIR /src/interchaintest/testsim/simd
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath \
    -ldflags="-s -w -X main.Version=local -X main.Commit=local" \
    -o /out/simd ./...

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates jq curl && \
    rm -rf /var/lib/apt/lists/*
COPY --from=builder /out/simd /usr/local/bin/simd

RUN useradd -u 1025 simd
USER simd
WORKDIR /home/simd
ENV SIMD_HOME=/home/simd/.simd

ENTRYPOINT ["/usr/local/bin/simd"]
