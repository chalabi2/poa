# Counter-example traces

When `quint run --invariant=<name>` surfaces a violation it emits an
Informal Trace Format file (`*.itf.json`). Those files live in this
directory and are translated by hand (or by
`scripts/itf_to_go_test.sh`) into Go table-driven test cases under
`keeper/quint_replay_test.go`.

Empty by default; counter-examples are committed alongside the fix so
the regression can never silently regress.
