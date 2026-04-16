# simd — POA test-chain binary

`simd` is a stripped-down Cosmos SDK chain used only by the
interchaintest suite. It wires up the minimum module set required to
exercise POA:

- `auth`, `bank`, `staking`, `slashing` (required by the SDK)
- `gov` (for authority-rotation tests)
- `consensus`, `upgrade`, `genutil`
- **`poa` — this module**

## Building the test image

```bash
# From the repo root:
docker build -f interchaintest/testsim/simd/Dockerfile -t chalabi2/poa-simd:local .
```

The `interchaintest` Go tests tag images as `chalabi2/poa-simd:local`
by default (see `interchaintest/setup_test.go#chainImage`). Override via
`POA_SIMD_IMAGE_TAG` if you're testing a published image instead.

## Files

| File            | Purpose                                                         |
|-----------------|-----------------------------------------------------------------|
| `main.go`       | Entry point; delegates to `NewRootCmd`                          |
| `app.go`        | Constructs the `*SimApp` with POA wired in                      |
| `cmd.go`        | Cobra plumbing: root command, init, start, keys, tx, query      |
| `Dockerfile`    | Multi-stage image; uses the official Go toolchain               |

These files are deliberately terse — they exist so the interchaintest
harness can stand up a chain. They are **not** meant as a production
reference app; chain builders should embed the POA module into their
own `app.go` instead.
