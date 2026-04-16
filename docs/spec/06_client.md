# Client

The module exposes its state through gRPC. REST and CLI are generated
from the gRPC service by the standard SDK tooling.

## gRPC service

```proto
service Query {
  rpc Params(QueryParamsRequest) returns (QueryParamsResponse) {
    option (google.api.http).get = "/poa/v1/params";
  }
  rpc Validators(QueryValidatorsRequest) returns (QueryValidatorsResponse) {
    option (google.api.http).get = "/poa/v1/validators";
  }
  rpc Validator(QueryValidatorRequest) returns (QueryValidatorResponse) {
    option (google.api.http).get = "/poa/v1/validators/{validator_addr}";
  }
  rpc PendingValidators(QueryPendingValidatorsRequest) returns (QueryPendingValidatorsResponse) {
    option (google.api.http).get = "/poa/v1/pending_validators";
  }
  rpc ConsensusPower(QueryConsensusPowerRequest) returns (QueryConsensusPowerResponse) {
    option (google.api.http).get = "/poa/v1/consensus_power/{validator_addr}";
  }
}
```

## CLI

The SDK's `autocli` generator produces these subcommands; they are
wired in `module/autocli.go`.

```text
<chaind> query poa params
<chaind> query poa validators
<chaind> query poa validator <operator-address>
<chaind> query poa pending-validators

<chaind> tx poa add-validator     [flags...]
<chaind> tx poa remove-validator  [validator-address] [flags...]
```

## REST / GRPC-gateway

All query RPCs are available over HTTP via the gRPC gateway at
`/poa/v1/...` (see the service annotations above).
