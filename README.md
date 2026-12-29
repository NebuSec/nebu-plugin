# NebuSec CLI plugin

Review code and cloud findings, check scan results, and run security scans from Codex or Claude Code.

## Connect Codex or Claude Code

You’ll need a NebuSec account and Codex or Claude Code running locally on macOS or Linux (x64 or arm64).

### 1. Install the plugin

#### Connect Codex

Find **NebuSec CLI** by **NebuSec** in the official Codex plugin directory.

- **Desktop app** — Open **Plugins → Public**, search for **NebuSec CLI**, and select **Install**.
- **Codex CLI** — Enter `/plugins` in Codex, search for **NebuSec CLI**, and select **Install**.

If **NebuSec CLI** doesn’t appear in the directory, you can use the Codex CLI to install it from NebuSec’s own marketplace.
Run these commands in your terminal only if you haven’t already installed the plugin.

```sh
codex plugin marketplace add NebuSec/nebu-plugin --ref main
codex plugin add nebu-cli@nebusec
```

<a id="install-from-the-nebusec-marketplace"></a>

#### Connect Claude

NebuSec CLI isn’t listed in Claude Code’s official marketplace yet.
Run these commands in your terminal to add the NebuSec marketplace, install the plugin, and check the result.

```sh
claude plugin marketplace add NebuSec/nebu-plugin
claude plugin install nebu-cli@nebusec
claude plugin list
```

Check that `nebu-cli@nebusec` is enabled.

### 2. Sign in to NebuSec

Start a new chat in your local project and ask Codex or Claude Code to check your connection.

> Use NebuSec CLI to list my repositories.
> If I’m signed out, help me sign in first.

If the agent lists your repositories, you’re connected.
If prompted, open the verification link in your browser, sign in, and choose **Read only**.
Enter the one-time code from your chat and approve the request only if you recognize the device.
Return to the chat to see your repositories.
Keep passwords and API keys out of chat.

<details>
<summary>What can I do with NebuSec CLI?</summary>

**Read only** lets you review scans and findings.
With **Triage**, you can also change a finding’s status or severity and pin it for later.

> Summarize the critical and high findings from the latest NebuSec scan of this repository.
> Don’t upload code or start a scan.

With **Write**, you can estimate costs for free or run a paid scan.

> Estimate the cost of scanning this connected repository with NebuSec.
> Show the scan depth and estimated price.
> Don’t upload code or start a scan.

The final quote can exceed the estimate.
To run a scan, replace `[amount]` with your maximum price in US dollars.

> Run one NebuSec scan of this connected repository only if the quote is at most [amount] USD.
> Track the scan and summarize the results.

</details>

<details>
<summary>How do I disconnect?</summary>

In your NebuSec account menu, open **Account security → Sessions**.
Use the last active time to find the **NebuSec Platform CLI** device you want to disconnect.
Select **Sign out** on that row to remove the device.
Any agent sharing that CLI session will need to sign in again.

If your agent uses `NEBUSEC_PLATFORM_API_KEY`, remove that variable from the agent’s environment.
Signing out a device leaves API keys active.

</details>

## Repository layout

- `plugins/nebu-cli/` is the installable, dual-format plugin source.
- `.agents/plugins/marketplace.json` is the Codex marketplace catalog.
- `.claude-plugin/marketplace.json` is the Claude Code marketplace catalog.
- `scripts/` assembles, validates, versions, and packages releases.
- `submission/` contains store listing copy.

Local build outputs belong in `build/` or `dist/`.
The nebu-cli release workflow assembles the signed binaries, updates the skill and checksums, and compresses the Claude directory.
It merges the complete plugin through a pull request before pushing the plugin tag.
The tagged workflow packages that prepared source for npm and GitHub release.
Claude community review can pin the complete Git source.

## Build a plugin package

The artifact directory must contain these release archives:

```text
nebu-linux-x64.tar.gz
nebu-linux-arm64.tar.gz
nebu-darwin-x64.tar.gz
nebu-darwin-arm64.tar.gz
```

Each archive must contain an executable named `nebu`.

```sh
scripts/build-plugin.sh 1.0.14 /path/to/artifacts build/nebu-cli
scripts/validate.sh build/nebu-cli
scripts/package-release.sh build/nebu-cli dist /path/to/artifacts
```

`VERSION` is the plugin package version. `NEBU_CLI_VERSION` independently pins the bundled CLI version, so plugin packaging fixes can ship without requiring a new CLI release.
The tagged release workflow validates the prepared binaries and compressed Claude directory, packages the plugin, then publishes `@nebusec/nebu-plugin` and the review ZIPs.
It copies the four public CLI archives from [`NebuSec/nebu-skill`](https://github.com/NebuSec/nebu-skill/releases) into the GitHub release without rebuilding them.

## Local testing

```sh
npm test
claude plugin validate ./plugins/nebu-cli --strict
claude --plugin-dir ./plugins/nebu-cli
```

To test a local build, point Claude Code or Codex at the assembled directory under `build/`.

## Authentication and safety

The plugin uses the existing NebuSec authentication flow. Credentials are read
from `NEBUSEC_PLATFORM_API_KEY` or the credential created by
`nebu auth login`; the plugin does not store a separate credential.

For Codex and Claude sessions, the skill prefers `nebu auth login --headless`.
The agent displays the NebuSec Platform verification URL and one-time code,
keeps the CLI waiting, and resumes the requested work after the user signs in
through their own browser. Users with a valid credential already stored for
the same operating-system account are not asked to sign in again.

Paid scans require a user-provided `--max-cost` limit. The skill never uses
unconditional `--yes`. State-changing triage, scan-control, patch-generation,
and pull-request actions require confirmation of the exact target and action.
