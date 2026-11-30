---
name: nebu-cli
description: Query NebuSec Platform security-scan results and run bounded security scans. Use when asked to inspect NebuSec projects, repositories, scans, code or cloud findings, estimate scan cost, triage findings, generate patches, or create remediation pull requests.
---

# NebuSec Platform CLI

Use the executable bundled with this skill. Resolve this skill's directory from
the loaded `SKILL.md`, then invoke `<skill-directory>/scripts/nebu`. Examples
below abbreviate that absolute launcher path as `nebu`; do not substitute a
different globally installed binary.

The CLI is non-interactive and agent-friendly. Data goes to stdout; progress,
warnings, and errors go to stderr. Add the global `--json` flag when structured
output will reduce ambiguity. Never invoke `nebu chat`; it is a human-facing
full-screen TUI and is outside the agent workflow.

The plugin supports macOS and Linux on x64 and arm64. If the bundled executable
cannot run, report the exact launcher error. On macOS, do not remove quarantine
or change Gatekeeper settings; ask the user to approve the blocked executable
in System Settings → Privacy & Security.

## Safety contract

- Begin by running `nebu auth status --json` unless the user only requested
  help or a free scan estimate that does not require authentication.
- Never display, log, copy, or transmit an API key. Authentication uses
  `NEBUSEC_PLATFORM_API_KEY` or the credential stored by the browser login
  flow described below.
- Only upload or scan code the user explicitly asked to scan and is authorized
  to submit to NebuSec. If ownership or authorization is unclear, ask first.
- Read-only list/get/status/export operations may run without extra
  confirmation when they directly answer the request.
- Before a state-changing command, state the exact repository/scan/finding IDs
  and action, then obtain confirmation. This includes finding triage, scan
  pause/resume/cancel/retry, spend-cap changes, patch generation/regeneration,
  and pull-request creation.
- Paid scans require a user-provided maximum quoted price. Use
  `--max-cost <usd>` and never use unconditional `--yes`.
- Prefer `--estimate-only` before a paid scan unless the user already supplied
  a maximum price and explicitly asked to start it.
- Multiple finding updates are not transactional. Warn that earlier updates
  remain applied if a later ID fails.
- Do not broaden repository, project, cloud environment, or finding scope
  beyond the user's request.

## Authentication and configuration

Backend URL precedence is `--api-url`, `NEBUSEC_PLATFORM_API_URL`, then
`https://platform.nebusec.ai`.

```sh
nebu auth status --json
nebu auth login
nebu auth login --headless
nebu auth login --api-key 'vega_…'
```

Exit 3 means authentication is missing. In an interactive Codex or Claude
session, prefer the device flow instead of asking the user to run a command:

1. Start `nebu auth login --headless` in a long-lived terminal session so its
   initial output is streamed while it continues polling.
2. Immediately show the user the exact verification URL and one-time user code
   printed by the command. Ask them to open that URL and complete sign-in in
   their own browser. The user code is safe to relay; do not expose any other
   device-session fields or credentials.
3. Keep the login process running while the user authorizes it. Do not operate
   the login page or ask the user to paste a password, API key, token, or
   browser callback into chat.
4. After the command prints `Signed in`, rerun `nebu auth status --json`, report
   the signed-in identity, and continue the original request.

The device flow expires after ten minutes. If it expires, explain that a fresh
link and code are required and only start another login attempt when the user
is ready. `nebu auth login` may open a local browser directly, but agents should
use `--headless` so the user always receives a visible link and code. An API key
provided through `NEBUSEC_PLATFORM_API_KEY` remains the unattended CI option;
never ask the user to paste a secret into chat.

## Projects, repositories, and scans

The hierarchy is project → repository → scan → finding. Projects use `pg_…`,
repositories `proj_…`, and scans `scan_…` identifiers. A unique project or
repository name can be used where the command accepts one.

```sh
nebu projects list
nebu projects get <project>
nebu projects repos <project>
nebu projects scans <project>

nebu repos list [--project <project>] [--git-remote github.com/org/repo]
nebu repos get <repo>
nebu repos scans <repo>

nebu scans list [--project <project> | --repo <repo>] [--limit N]
nebu scans get <scan_id>
nebu scans get <scan_id> --live
nebu scans get <scan_id> -s
```

Use `scans get -s` for inexpensive polling. Use `--json` when exact fields or
machine-readable output are needed.

## Code findings

Prefer narrow filters before fetching full finding detail.

```sh
nebu findings list --scan <scan_id>
nebu findings list --repo <repo> --severity critical,high --status confirmed
nebu findings list --project <project> --file-prefix src/api/ --limit 20
nebu findings list --scan <scan_id> --cwe CWE-89 -q 'sql injection'
nebu findings get --scan <scan_id> <finding_id>
nebu findings get --scan <scan_id> <finding_id> --full
nebu findings export --scan <scan_id> [--finding <finding_id>]
```

Finding display IDs are unique only within a repository, so `get` needs the
scan containing the finding. Use `--cursor` to continue a page or `--all` only
when the user really needs every result.

The following commands modify server state and require exact confirmation:

```sh
nebu findings mark --repo <repo> pending|valid|invalid|fixed <finding...>
nebu findings mark-fixed --repo <repo> <finding...>
nebu findings invalid --repo <repo> <finding...>
nebu findings ack --repo <repo> <finding...>
```

## Cloud findings

Cloud findings are separate from code findings and use cloud project or
environment IDs. `--project` and `--env` are mutually exclusive.

```sh
nebu findings cloud list
nebu findings cloud list --project <cloud_project_id>
nebu findings cloud list --env <env_id>
nebu findings cloud list --severity critical,high --status open --limit 20
nebu findings cloud list --class exposure --flag new --sort newest
nebu findings cloud list --run <run_id>
nebu findings cloud get <finding_id> [--env <env_id>] [--full]
```

A scoped API key needs `cloudsec:read`. A 403 may mean either insufficient
scope or that Cloud Security is not enabled; report the backend's exact error.

## Scan estimates and paid scans

Estimate without creating a scan:

```sh
nebu scans run --path <authorized-path> --estimate-only
```

After showing the estimate, ask the user for a maximum acceptable quoted price.
Only then start the scan:

```sh
nebu scans run --path <authorized-path> --max-cost <usd> [--cost-cap <usd>] [--wait]
```

`--max-cost` is the consent gate. If the server-issued quote exceeds it, the
CLI exits 6 without starting the scan. `--cost-cap` is a separate server-side
spend cap. Never add `--yes`.

Without `--wait`, report the new scan ID and poll with `scans get -s` only as
needed. With `--follow --json`, stdout is NDJSON and the final scan detail is
the last line.

Scan control changes state and requires confirmation:

```sh
nebu scans pause|resume|cancel|retry <scan_id>
nebu scans cost-cap <scan_id> <usd>
```

## Patches and pull requests

Read-only patch status/get operations do not require a second confirmation.
Generating or regenerating a patch does.

```sh
nebu findings patch status <finding-id> --scan <scan-id>
nebu findings patch get <finding-id> --scan <scan-id> [--wait]
nebu findings patch generate <finding-id> --scan <scan-id> [--wait]
```

Pull-request creation changes the connected repository. Confirm the scan,
finding IDs, target repository, and that all required patches are available:

```sh
nebu findings pr status [<finding-id>] --scan <scan-id> [--wait]
nebu findings pr create <finding-id>... --scan <scan-id> [--timeout 10m]
```

The CLI does not modify local Git and does not mark findings fixed. A timeout
or Ctrl+C stops only the local wait; backend work can continue. Preserve and
show the recovery command printed on stderr.

## Exit codes

| Code | Meaning | Response |
|---|---|---|
| 0 | Success | Continue |
| 1 | API, transport, permission, or billing error | Report stderr and request ID |
| 2 | Usage error or ambiguous scope/name | Correct arguments or use IDs |
| 3 | Not authenticated | Start the browser device flow above, or use a configured environment credential |
| 4 | Resource not found | Recheck the scoped ID |
| 5 | Waited scan failed or was cancelled | Inspect and report `failure_reason` |
| 6 | Cost consent missing/refused or maximum exceeded | Stop and ask for a new explicit limit |
| 7 | Patch or PR wait timed out | Show the recovery command |
| 130 | Local wait interrupted | Explain that backend work may continue |

Errors include a request ID when available. Include it when reporting backend
problems to the user or NebuSec support.
