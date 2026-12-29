# NebuSec CLI plugin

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

## Authentication

The plugin authenticates with `NEBUSEC_PLATFORM_API_KEY` or the credential
stored by `nebu auth login`. It connects to `https://platform.nebusec.ai` by
default; `NEBUSEC_PLATFORM_API_URL` overrides the API base URL.

Installation does not sign the user in. When no valid credential exists, the
agent runs `nebu auth login --headless`, presents a NebuSec Platform URL and a
one-time code, and waits while the user completes sign-in in their own browser.
The saved credential is reused on later runs for the same operating-system
user; unattended CI should use `NEBUSEC_PLATFORM_API_KEY` instead.

Paid scans are never started with unconditional consent. Ask the agent to
estimate first, then provide an explicit maximum price if you want it to run a
scan.

## Support

- Product: <https://nebusec.ai/>
- Privacy: <https://nebusec.ai/privacy/>
- Terms: <https://nebusec.ai/terms/>
- [NebuSec Help Center](https://nebusec.ai/help/)

## License

Use of the NebuSec plugin and service is governed by the
[NebuSec Terms of Service](https://nebusec.ai/terms/).
