# NebuSec CLI listing

## Public metadata

- **Name:** NebuSec CLI
- **Developer:** NebuSec
- **Codex category:** Developer Tools
- **Website:** https://nebusec.ai/
- **Support:** https://nebusec.ai/help/
- **Privacy:** https://nebusec.ai/privacy/
- **Terms:** https://nebusec.ai/terms/

### Short description

Scan code and triage findings

### Long description

NebuSec CLI connects Codex and Claude Code to NebuSec Platform. Inspect code
and cloud findings, check scan status, estimate scan cost, run scans with a
strict user-selected price ceiling, generate remediation patches, and create
pull requests without leaving the coding workflow.

The plugin uses the user's existing NebuSec account and never includes an API
key. Read-only requests can run directly. Paid scans and state-changing
triage, scan-control, patch, and pull-request operations require explicit
scope and confirmation.

Requires a local Codex or Claude Code environment on macOS or Linux (x64 or
arm64). Windows and browser-only ChatGPT sessions are not supported in this
version.

## Starter prompts

1. Show the critical and high NebuSec findings for this repository.
2. Estimate the cost of scanning this workspace without starting a scan.
3. Check the latest NebuSec scan and summarize what needs attention.

## Release notes template

Adds the self-contained NebuSec CLI plugin for Codex and Claude Code, including
code and cloud finding queries, bounded scan execution, remediation workflows,
four local platform runtimes, and agent safety rules for spend and mutations.
