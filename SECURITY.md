# Security Policy

## Supported versions

| Branch / tag series | Status       |
|---------------------|--------------|
| `main` / `v1.x`     | supported    |
| `release/v0.53.x`   | supported    |
| older               | not supported |

## Reporting a vulnerability

**Do not open a public issue.** Email the maintainer directly:

> **chalabi@jchalabi.xyz**

Include:

- a description of the vulnerability,
- steps to reproduce (ideally a minimal test case or on-chain tx that demonstrates it),
- the branch and commit SHA or tag,
- your disclosure timeline preference.

You can also use GitHub's [private vulnerability reporting](https://github.com/chalabi2/poa/security/advisories/new) if you prefer.

## Response SLA

- Acknowledgement within **48 hours**.
- Triage + severity within **5 business days**.
- Fix + coordinated disclosure:
  - Critical: target 7 days.
  - High: target 14 days.
  - Medium/low: target 30 days.

Credit is given unless the reporter requests anonymity.

## Scope

In scope: the Go module, proto definitions, ante decorator, Quint spec, and release artifacts under `github.com/chalabi2/poa`.

Out of scope: downstream chains' app-wiring, the native Cosmos SDK `x/poa` module (report to the SDK team), and third-party forks.
