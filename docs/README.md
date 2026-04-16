# POA module — documentation index

This directory documents both the module itself (for chain builders
integrating it) and the project planning (for maintainers).

## For chain builders

`spec/` contains the Cosmos-SDK-style per-module reference. It is written
in the same shape as the SDK's core module docs: concepts, state,
messages, events, parameters, client, migration.

- [01_concepts.md](spec/01_concepts.md) — what POA is and when you want it
- [02_state.md](spec/02_state.md) — KV store layout
- [03_messages.md](spec/03_messages.md) — `MsgAddValidator`, `MsgRemoveValidator`
- [04_events.md](spec/04_events.md) — typed events emitted by the handlers
- [05_params.md](spec/05_params.md) — parameters and governance
- [06_client.md](spec/06_client.md) — gRPC, REST, and CLI endpoints
- [07_migration.md](spec/07_migration.md) — how to adopt this module in an existing chain

## For maintainers

`plans/` is the extraction playbook — the four planning documents that
drove this repo's creation. They are kept in-tree as a permanent record
of the "why" behind the current layout.

- [plans/EXTRACTION_PLAN.md](plans/EXTRACTION_PLAN.md)
- [plans/TEST_PLAN.md](plans/TEST_PLAN.md)
- [plans/SPEC_PLAN.md](plans/SPEC_PLAN.md)
- [plans/RELEASE_PLAN.md](plans/RELEASE_PLAN.md)
