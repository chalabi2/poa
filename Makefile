#!/usr/bin/make -f

SHELL := /usr/bin/env bash

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------

MODULE         := github.com/chalabi2/poa
GO             ?= go
GOLANGCI_LINT  ?= golangci-lint
BUF            ?= buf
QUINT          ?= quint

PROTO_DIR      := proto
COVER_FILE     := cover.out

# ---------------------------------------------------------------------------
# Help
# ---------------------------------------------------------------------------

.PHONY: help
help: ## Show this help.
	@awk 'BEGIN{FS=":.*##"; printf "Usage:\n  make \033[36m<target>\033[0m\n\nTargets:\n"} \
	    /^[a-zA-Z0-9_\-]+:.*?##/ { printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# ---------------------------------------------------------------------------
# Build & lint
# ---------------------------------------------------------------------------

.PHONY: build
build: ## Compile all packages.
	$(GO) build ./...

.PHONY: tidy
tidy: ## Run go mod tidy on both modules.
	$(GO) mod tidy
	cd interchaintest && $(GO) mod tidy

.PHONY: lint
lint: ## Run golangci-lint.
	$(GOLANGCI_LINT) run ./...

.PHONY: lint-fix
lint-fix: ## Run golangci-lint with --fix.
	$(GOLANGCI_LINT) run --fix ./...

.PHONY: format
format: ## Run gofmt + goimports.
	gofmt -w .
	goimports -w -local $(MODULE) .

# ---------------------------------------------------------------------------
# Test
# ---------------------------------------------------------------------------

.PHONY: test
test: ## Run unit tests.
	$(GO) test -race -timeout 5m ./...

.PHONY: test-short
test-short: ## Run only fast tests.
	$(GO) test -race -short ./...

.PHONY: test-cover
test-cover: ## Run unit tests with coverage.
	$(GO) test -race -covermode=atomic -coverprofile=$(COVER_FILE) ./...
	$(GO) tool cover -func=$(COVER_FILE) | tail -20

.PHONY: test-cover-html
test-cover-html: test-cover ## Render coverage as HTML.
	$(GO) tool cover -html=$(COVER_FILE)

.PHONY: test-fuzz
test-fuzz: ## Run fuzz targets briefly.
	$(GO) test -run=^$$ -fuzz=. -fuzztime=30s ./types/...
	$(GO) test -run=^$$ -fuzz=. -fuzztime=30s ./ante/...

.PHONY: test-ictest
test-ictest: ## Run interchaintest E2E suite (requires Docker).
	cd interchaintest && $(GO) test -v -race -timeout 30m -run 'TestE2E_' ./...

# ---------------------------------------------------------------------------
# Protobuf
# ---------------------------------------------------------------------------

.PHONY: proto-all
proto-all: proto-format proto-lint proto-gen ## Format + lint + generate proto.

.PHONY: proto-gen
proto-gen: ## Generate *.pb.go from proto files.
	./scripts/protocgen.sh

.PHONY: proto-format
proto-format: ## Format proto files.
	$(BUF) format -w $(PROTO_DIR)

.PHONY: proto-lint
proto-lint: ## Lint proto files.
	cd $(PROTO_DIR) && $(BUF) lint

.PHONY: proto-check-breaking
proto-check-breaking: ## Detect breaking proto changes vs. main.
	cd $(PROTO_DIR) && $(BUF) breaking --against '.git#branch=main'

# ---------------------------------------------------------------------------
# Mocks
# ---------------------------------------------------------------------------

.PHONY: mocks
mocks: ## Regenerate gomock mocks.
	./scripts/mockgen.sh

# ---------------------------------------------------------------------------
# Quint spec
# ---------------------------------------------------------------------------

.PHONY: spec-typecheck
spec-typecheck: ## Typecheck Quint specification.
	$(QUINT) typecheck spec/poa.qnt

.PHONY: spec-run
spec-run: ## Randomized simulation of Quint spec.
	$(QUINT) run --invariant=allSafetyInvariants --max-samples=5000 --max-steps=20 spec/poa.qnt

.PHONY: spec-verify
spec-verify: ## Bounded model check via Apalache.
	$(QUINT) verify --backend apalache --max-steps 8 --invariant=allSafetyInvariants spec/poa.qnt

# ---------------------------------------------------------------------------
# Housekeeping
# ---------------------------------------------------------------------------

.PHONY: clean
clean: ## Remove build artefacts.
	rm -rf build dist bin
	rm -f $(COVER_FILE)

.PHONY: vulncheck
vulncheck: ## Run govulncheck.
	$(GO) run golang.org/x/vuln/cmd/govulncheck@latest ./...
