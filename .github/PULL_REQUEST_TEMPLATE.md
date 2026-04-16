<!--
Thanks for contributing! Please fill out the checklist below so reviewers
can get to the substance of your PR quickly.
-->

## Summary

<!-- One or two sentences. What does this PR change and why? -->

## Backwards compatibility

<!-- Does this change affect on-chain state, proto wire types, or the
module account? If so, call out the migration plan. -->

## Checklist

- [ ] Signed-off-by line (DCO) present on all commits
- [ ] `make test` passes locally
- [ ] `make lint` passes locally
- [ ] New behaviour is covered by a unit or integration test
- [ ] If the state machine changed: Quint spec updated in `spec/` and
      `make spec-run` passes
- [ ] CHANGELOG.md updated under `## [Unreleased]`

## Linked issues

<!-- Fixes #123 -->
