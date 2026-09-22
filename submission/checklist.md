# Plugin submission checklist

## Release prerequisites

- [ ] Run `scripts/set-version.sh X.Y.Z` and review every changed manifest.
- [ ] Set `NEBU_CLI_VERSION` to the CLI release bundled by this plugin.
- [ ] Publish the matching `v$(cat NEBU_CLI_VERSION)` release in the public `NebuSec/nebu-skill` repository.
- [ ] Confirm that release contains all four required `nebu-*.tar.gz` assets.
- [ ] Bootstrap `@nebusec/nebu-plugin` once with traditional npm auth, then
      configure this repository and `.github/workflows/release.yml` as its npm
      Trusted Publisher.
- [ ] Allow the release workflow to push the verified runtime bundle to
      `main`, or provide an equivalent GitHub App token if branch protection
      blocks `GITHUB_TOKEN`.
- [ ] Confirm the review account has no MFA/email challenge, contains sample
      projects, scans, code findings, and cloud findings, and has only limited
      test credit.
- [ ] Keep review credentials out of Git and enter them only in the submission
      portals.

## Automated verification

- [ ] `npm test`
- [ ] `scripts/build-plugin.sh X.Y.Z artifacts build/nebu-cli`
- [ ] `scripts/package-release.sh build/nebu-cli dist artifacts`
- [ ] `claude plugin validate build/nebu-cli --strict`
- [ ] Verify the assembled native runtime reports `nebu $(cat NEBU_CLI_VERSION)` on macOS and
      Linux; keep the human-facing `chat` subcommand out of agent workflows.
- [ ] Verify `dist/SHA256SUMS` and the plugin's internal `SHA256SUMS`.
- [ ] Verify both ZIP files are below 256 MiB and contain no secrets or source.

## OpenAI / Codex directory

1. In the OpenAI plugin submission portal, create a **Skills only** plugin.
2. Upload `nebu-codex-plugin-vX.Y.Z.zip`.
3. Copy listing text and starter prompts from `listing.md`.
4. Enter the five positive and three negative cases from `evals.json`.
5. Declare macOS/Linux local execution, unsupported Windows/browser-only
   sessions, authentication, paid-scan behavior, and the unsigned macOS binary.
6. Enter regions, release notes, support/legal URLs, and demo credentials.
7. Submit for review. Approval does not publish automatically; choose the
   publication time in the portal after approval.

OpenAI's public directory is shared by ChatGPT and Codex, but this release is
explicitly a local-execution plugin. Do not claim browser-only support.

## Claude community marketplace

1. Run `claude plugin validate build/nebu-cli --strict` and representative
   `claude plugin eval` cases before submission.
2. Push the reviewed release commit and tag to `NebuSec/nebu-plugin`; verify
   the release workflow then synced all four `libexec` binaries to `main`.
3. Submit the public repository through the Claude Console plugin form, or the
   claude.ai organization form when using a Team/Enterprise organization.
4. Specify `plugins/nebu-cli` as the plugin subdirectory if requested.
5. After approval, verify the pinned commit in `claude-plugins-community` and
   wait for the catalog's nightly synchronization.

The Anthropic-maintained official marketplace is curated separately and has no
application process; submit to the community marketplace.
