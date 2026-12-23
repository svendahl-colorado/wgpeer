# svendahl project review: wgpeer

- **Date:** 2026-12-23 (first project review; stage 3 of setup's "Existing project" order)
- **svendahl version:** 0.1.2 (`tools/svendahl/VERSION`)
- **Profile:** lite. **Triggers:** secrets. **Stacks:** bash, github-actions. **Floor:** lite, enforce (`.claude/settings.json`)
- **Baseline:** README ACs AC-01..AC-17 and THREAT-MODEL.md, approved by Steven Lindahl on 2026-12-23
- **Rules checked:** 144, from `python -I tools/applicable-rules.py --profile lite --triggers secrets --stacks bash,github-actions --format table` (framework root `C:\svendahl\claude\svendahl`)
- **Reviewer:** claude-opus-5-5 (Claude Code, opusplan). No review agents: `review project` dispatches none.
- **Not checked here:** GitHub repository settings and account settings. The brief said not to touch GitHub, so the rows that need them are marked **not checked**, and Sven checks them.

Status values: **met** (with evidence), **gap** (with fix), **n/a** (with reason), **not checked** (with reason). "Verified" means it was read or run on this machine today. Anything not verified is marked unverified.

## Commands run (04-08)

| Command (in `wgpeer/`) | Exit | Output |
|---|---|---|
| `shellcheck -x --severity=warning wgpeer` (CRLF working copy) | 1 | 142 × SC1017 "literal carriage return", 1 × SC1090 |
| `git show HEAD:wgpeer \| shellcheck -x --severity=warning -` | 0 | clean |
| `git show HEAD:wgpeer \| shellcheck -` (all severities) | 0 | 2 × SC2012 (info, `ls -t` at line 103) |
| `git show HEAD:wgpeer \| shfmt -d` | 1 | 248 lines differ from shfmt's default style |
| `git show HEAD:wgpeer \| bash -n` | 0 | syntax OK |
| `git ls-files --eol` | 0 | all 5 tracked files `i/lf w/crlf attr/` |
| `git config --show-origin core.autocrlf` | 0 | `file:C:/Program Files/Git/etc/gitconfig  true` |
| `git check-ignore -v .claude/settings.local.json` | 0 | ignored only by `~/.config/git/ignore:1` |
| `python -I .../emit-instructions.py --project . --profile lite --triggers secrets --stacks bash,github-actions --check` | 0 | `checked 7 files, drift 0` |
| `Get-FileHash -Algorithm SHA256` (framework and vendored `check-citations.py`) | 0 | both `e4abb15d…e75d`, matching `tools/svendahl/VERSION` |
| `git grep -nE '[A-Za-z0-9+/]{43}=' HEAD` | 1 | no key-like strings in tracked files |
| `git tag`; `git rev-parse --is-shallow-repository` | 0 | no tags in this checkout; the checkout is shallow (`true`), so tags on GitHub weren't seen |
| `command -v bats gitleaks` | 1 | neither is installed |

## 00 Governance

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 00-01 | No `WAIVERS.md` | gap | Add `WAIVERS.md` from `templates/WAIVERS.md` with the first waiver chosen in stage 4 |
| 00-02 | No waivers yet | n/a | none |
| 00-03 | This is the first quarterly check | n/a | Applies from the third check on |
| 00-06 | This file records the met/gap counts per phase (Summary) | met | Re-run each quarter |
| 00-14 | No change in flight. Baseline: problem written (README:18-22), ACs confirmed; the open `[NEEDS CLARIFICATION]` is on Problem, not on an AC | n/a | Checked per change |
| 00-15 | No merge in scope. A future merge can't meet item 1 (no AC tests; see 02-04) | n/a | Checked per change; depends on G-07 |
| 00-16 | README (requirements, design, profile record) and a one-page THREAT-MODEL.md, as the Lite table asks; no extra documents | met | none |
| 00-17 | Code and CI are in git. The svendahl files (`AGENTS.md`, `CLAUDE.md`, `.claude/`, `tools/`, `THREAT-MODEL.md`, README changes) are uncommitted | gap | Commit them in the stage 5 batch |
| 00-18 | Stage 5 plans one branch and one PR | n/a | Applies in stage 5 |
| 00-20 | No merge in scope; past merges predate svendahl (not checked, by the brief) | n/a | From stage 5: approver review, green CI, a recorded independent review |
| 00-21 | `AGENTS.md`/`CLAUDE.md` (generated digest), README "svendahl" section, `.claude/settings.json` | met | Keep them current through `review` |
| 00-25 | README:105-112; floor `SVENDAHL_PROFILE=lite` (`.claude/settings.json:5`) matches; no new trigger (review step 5) | met | See judgement point J-1 |
| 00-26 | No conflicting layers found; the project names no overlay | met | none |
| 00-27 | README:111, all four roles Steven Lindahl | met | none |

## 01 Planning

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 01-01 | Setup's plan and this review's plan both have Sources checked (run log rows 6 and 15+) | met | none |
| 01-02 | External APIs: none | n/a | none |
| 01-03 | `require-sources-checked.js` is a fail-closed PreToolUse hook on ExitPlanMode (`svendahl/hooks/hooks.json`). It refused this review's first exit at 11:33 and passed the second | met | none |
| 01-04 | No earlier decision changed | n/a | none |
| 01-05 | `.claude/settings.json:8` `"defaultMode": "plan"` | met | none |
| 01-06 | No code-changing plan without Sources checked | met | none |
| 01-07 | Setup plan: evidence file 4/4 FOUND (log row 6); this plan: `Citation check: n/a` (no quote supports a decision) | met | none |
| 01-08 | Not a new build | n/a | none |
| 01-10 | README "Dependencies" (README:89-94), each with its reason | met | none |
| 01-12 | No API, quota or model calls | n/a | none |
| 01-14 | Ask rules on `git push` in user settings (`~/.claude/settings.json:21-24`). 01-14 asks for an ask rule **and** a blocking hook; the svendahl hooks include no push hook (`hooks.json`) | gap | See 03-81 (G-05) |
| 01-15 | No new plan beyond this review | n/a | none |
| 01-16 | `emit-instructions.py --check`: 7 files, drift 0; checker hash matches VERSION | met | none |
| 01-17 | Who and evidence are written (README:20-21). Cost is `[NEEDS CLARIFICATION]` (README:22). No outcome or success measure line | gap | Sven answers the cost, and adds one outcome/success line (G-10) |
| 01-21 | All 17 ACs carry `confirmed by Steven Lindahl (2026-12-23)` | met | none |
| 01-22 | No plan in flight | n/a | Short-form "DoR met" in the next code plan |
| 01-23 | Recorded as one answer for all 17 ACs (README:112). The rule asks for one by one | gap | Confirm each AC, or waive with a reason (G-11) |
| 01-25 | README states no performance targets | n/a | none |
| 01-26 | No external API or model | n/a | none |

## 02 Design

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 02-01 | README plus THREAT-MODEL.md (the `secrets` trigger asks for a one-page threat model) | met | none |
| 02-02 | Both written from the current code today; `git diff --stat HEAD -- wgpeer .github` is empty | met | none |
| 02-04 | README:71-87: every AC says "none yet"; there are no test files | gap | bats-core tests named `AC-xx` (G-07) |
| 02-05 | THREAT-MODEL.md:43-47, M1 to M4 | met | none |
| 02-09 | No ADRs | n/a | none |
| 02-11 | THREAT-MODEL.md:53-55, T01 to T03 "none yet" | gap | Tests `test_t01_…` to `test_t03_…` (G-07) |
| 02-12 | No design change in flight | n/a | none |
| 02-16 | Design approved 2026-12-23 before any code change | met | none |
| 02-19 | No data store; the only input is the config file, read whole (small) | n/a | none |

## 03 Implementation

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 03-01 | Conflicts with the framework are reported here (03-70 style, 03-71 tests, 03-03 inputs) | met | none |
| 03-02 | Functions are small. Some lines are hard to read: wgpeer:140 (a one-line awk loop) and wgpeer:103 (rollback in one line); comments mostly say *what* | gap (low) | Comes out of the shfmt pass and the remove-rollback fix (G-08, G-04) |
| 03-03 | `--ip` is checked only for duplicates (wgpeer:83, 89) and goes into `wg0.conf` as given (wgpeer:101). Settings from the sourced file (`WG_IF`, `ENDPOINT`, `DNS`, `MTU`, `CLIENT_ALLOWED_IPS`, `KEEPALIVE`) are not validated. `WG_IF` is expanded inside a `bash -c` string (wgpeer:50), so a crafted value runs as root (the same trust as T02) | gap (security) | Allowlist checks: `--ip` is a free IPv4 address in the server's /24; `WG_IF` matches `^[A-Za-z0-9_=+.-]{1,15}$`; validate the other settings; drop `bash -c` for a direct process substitution (G-02) |
| 03-04 | Root only (wgpeer:40); client configs under umask 077 (wgpeer:107); backups keep the mode (`cp -p`, wgpeer:51). **But** `remove` writes `wg0.conf.new` (wgpeer:144) with root's default umask (usually 022) before `chmod --reference`, so for a moment the server's private key and the PSKs sit in a world-readable file | gap (security) | `umask 077` at script start, or create `.new` with `install -m 600`/`mktemp`, before writing (G-03) |
| 03-05 | No key-like strings in tracked files (`git grep`); svendahl's `secret-guard.js` runs on writes and prompts (`hooks.json`). No secret scanner in pre-commit or CI, and agent read-deny is incomplete (03-78) | gap (security) | gitleaks in CI (pinned, per 05-17) and pre-commit (G-06); read-deny (G-01) |
| 03-06 | `set -euo pipefail` and `die`; `add` rolls back on a failed apply (wgpeer:103). `remove` doesn't roll back (wgpeer:146, documented in AC-12). If `add` fails after the apply (writing the client config), the peer stays live with no config. Rate limits: no costly outward action | gap | Roll `remove` back like `add`; write the client config before the apply, or remove the peer on failure (G-04). Changes AC-12, so it needs Sven's OK |
| 03-07 | No new dependencies | met | none |
| 03-08 | No tests; CI runs shellcheck and `bash -n` | gap | G-07 |
| 03-10 | At Lite with `secrets`: ASVS 5.0.0 chapters V11 (cryptography) and V13 (configuration, secret storage). V11: no own cryptography; keys come from `wg genkey`/`wg genpsk` (wgpeer:92, 95). V13: secrets are in files with root-only modes, except for the `.new` window (03-04); `wg0.conf.bak-*` backups with PSKs pile up with no retention or deletion. No chapter checklist (02-22 is Standard only). Item numbers not re-checked against the ASVS text (unverified) | gap | Fix the `.new` window (G-03); add a backup retention rule (keep the last N) or document the accepted risk (G-12) |
| 03-11 | bash and wireguard-tools come from Fedora (supported release, unverified today). Local shellcheck 0.11.0; latest v0.12.0 (shellcheck releases page, 2026-12-23). CI uses Ubuntu's apt package, version unpinned | met (note) | Optional: update local shellcheck |
| 03-67 | wgpeer:1 `#!/usr/bin/env bash`, wgpeer:4 `set -euo pipefail` | met | none |
| 03-68 | `shellcheck -x --severity=warning` on the committed blob: exit 0 | met | none |
| 03-69 | CI fails on warnings (ci.yml:21). Locally, the CRLF checkout makes shellcheck fail (SC1017) | met (CI); gap (local) | `.gitattributes` `* text=auto eol=lf` and renormalize (G-09) |
| 03-70 | No formatter configured; `shfmt -d` shows 248 lines | gap | Add `.editorconfig` with the house style, run `shfmt -w` once, add `shfmt -d` to CI (G-08) |
| 03-71 | No bats tests; bats not installed | gap | G-07 |
| 03-72 | 173 lines, no data structures beyond awk arrays | met (note) | Close to the ~200-line limit: the G-02 to G-04 fixes may push it over. Decide bash or Python before stage 5 (J-2) |
| 03-77 | No merge in scope | n/a | From stage 5: a fresh-context agent review recorded, and Sven's OK naming it |
| 03-78 | User settings deny `.env*`, `*.pem`, `*.key`, `~/.claude/.credentials.json` (`~/.claude/settings.json:4-18`). Not denied: `~/.ssh/**`, cloud CLI folders (for example `~/.oci/**`, `~/.aws/**`), token stores (for example `~/.config/gh/**`, `~/.git-credentials`). WireGuard files (`**/wg0.conf*`, `**/clients/*.conf`, `**/*privatekey*`). The repo's settings have no Read deny | gap (security) | Add Read and Edit deny rules for those paths in user settings (03-78 names user or managed). Sven edits them; the agent can't (03-84) (G-01) |
| 03-79 | No `sandbox` key in user, project or local settings | gap | Turn on the Claude Code sandbox if it's available on Windows (unverified), with the same denied paths and a network allowlist; otherwise waive with the reason (G-13) |
| 03-80 | The agent runs as the interactive user, not a service account | met | none |
| 03-81 | Ask rules for `git push` (Bash and PowerShell) in user settings. No blocking push hook (`hooks.json` has none) | gap | A PreToolUse hook that blocks push forms the ask rules miss (for example `git -C … push`, `gh` commands that push). Framework or overlay item (G-05) |
| 03-83 | No ask rules on install commands (`winget`, `pip`, `npm`, `apt`, `dnf`) in user or project settings | gap | Add ask rules (G-05) |
| 03-84 | `.claude/settings.json:9-12` denies Edit of both project settings files. The deny covers the Edit tool only, not a shell write; there are no managed settings; writes outside the working folders aren't blocked (unverified) | gap | A ConfigChange/PreToolUse hook that blocks shell writes to `.claude/settings*.json`, or managed settings (G-05) |
| 03-85 | `stop-checks.js` runs at Stop but finds no `.claude/svendahl.json`, so no checks run. They were left open in setup because of CRLF | gap | After G-09: `.claude/svendahl.json` with `shellcheck -x --severity=warning wgpeer`, `bash -n wgpeer`, `shfmt -d wgpeer`, and later `bats test/` (G-09) |
| 03-86 | No tests, so no test-weakening check | gap | With G-07: a check in CI and Stop that fails when a `.bats` file is deleted or `@test` count drops (G-07) |
| 03-87 | No per-project allowlist. This coding session has send-capable connectors loaded (Gmail, Microsoft 365 Outlook) and content-fetching ones (Google Drive, Docs) | gap (security) | Deny `mcp__*` in the project's settings except what wgpeer needs (none), or turn the connectors off for this folder; record the allowlist (G-01b). The exact mechanism for claude.ai connectors isn't verified |
| 03-88 | `audit-approval.js` asks before `/svendahl audit` (`hooks.json` Skill matcher) | met | none |
| 03-89 | The hook refused this review's plan until Sources checked was added (11:33) | met | none |
| 03-91 | `.claude/settings.json:8` | met | none |
| 03-107 | No performance change | n/a | none |
| 03-108 | No performance change | n/a | none |
| 03-110 | Reads one small config file; `parse_peers` runs up to 4 times per `add` (fine at this size) | met | none |
| 03-111 | No network calls (`wg` and `wg-quick` are local) | n/a | none |

## 04 Testing

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 04-01 | No tests for any behaviour | gap | G-07 |
| 04-02 | No change in flight | n/a | none |
| 04-03 | No tests yet. Hermetic tests need stubbed `wg`/`wg-quick` and a temp `WG_DIR` | n/a | Design G-07 this way |
| 04-04 | No tests | n/a | none |
| 04-05 | No paid or live calls | met | none |
| 04-06 | No tests; CI has no retries | met | none |
| 04-07 | No tests | n/a | none |
| 04-08 | This report shows its commands and output | met | none |
| 04-09 | CI runs on every push and PR (ci.yml:4-7). No pre-commit fast checks; Stop checks are off (03-85) | gap | G-09 |
| 04-10 | Not measured (no coverage tool for bash) | gap (low) | Optional: kcov with bats, measured only (Lite) (G-07) |
| 04-13 | One exclusion, `# shellcheck disable=SC1090` (wgpeer:13), with no reason given | gap (low) | Add the reason on the same comment (G-08) |
| 04-30 | No tests of malformed or hostile input; `--ip` isn't validated | gap | G-02 plus tests in G-07 |

## 05 Release

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 05-01 | No tags in this shallow checkout; no version string in the script | gap | Start at `v1.0.0` (or `v0.x`) by hand at stage 5's merge; add `--version` (G-14) |
| 05-02 | No commit-message check; history not read (shallow, and GitHub out of scope) | gap (low) | Use Conventional Commits in stage 5; optional check in CI (G-14) |
| 05-03 | Lite: a tag by hand is enough | n/a | none |
| 05-04 | No `CHANGELOG.md` | gap | Keep a Changelog 1.1.0 file with a Security section (G-14) |
| 05-05 | No release in scope | n/a | none |
| 05-07 | No package ecosystem, so no lockfile | n/a | none |
| 05-08 | See 03-83 | gap | G-05 |
| 05-09 | Runtime tools come from the distro's signed packages | met | none |
| 05-10 | No unused dependencies (each one in README:91-94 is used) | met | none |
| 05-11 | No `.github/dependabot.yml`; the repo has the `github-actions` ecosystem | gap | `dependabot.yml` with `github-actions`, weekly (G-15) |
| 05-12 | Repo setting on GitHub | not checked | Sven checks Dependabot alerts and security updates on GitHub |
| 05-13 | No pip or npm ecosystem | n/a | none |
| 05-14 | No packaged dependencies to audit | n/a | none |
| 05-15 | ShellCheck released v0.12.0 and shfmt v3.15.0 this month (release pages, 2026-12-23); wireguard-tools not re-checked | met | none |
| 05-16 | ci.yml:17 `actions/checkout@v4` (a tag, not a SHA) | gap (security) | Pin to the full SHA from `actions/checkout`'s own repo, with the version in a comment (G-15) |
| 05-17 | No security scanner in CI yet | n/a | When gitleaks is added (G-06), pin it by SHA and give it no secrets |
| 05-18 | No dependabot config | gap | G-15 |
| 05-19 | ci.yml:9-10 `permissions: contents: read`. The repo's default token setting is on GitHub | met (workflow); not checked (repo) | Sven checks "Workflow permissions: read" on GitHub |
| 05-20 | No `${{ }}` expressions in `run:` | met | none |
| 05-21 | Triggers are `push` and `pull_request` only | met | none |
| 05-22 | No secrets used | met | none |
| 05-23 | `runs-on: ubuntu-latest` | met | none |
| 05-24 | No CODEOWNERS | gap (low) | `.github/CODEOWNERS` covering `.github/workflows/` and `.github/dependabot.yml` (G-15) |
| 05-25 | `timeout-minutes: 5` (ci.yml:15); no `concurrency` | gap (low) | Add `concurrency` with cancel-in-progress (G-15) |
| 05-36 | Lite: a tag and the changelog; neither exists | gap | G-14 |

## 06 Deploy and operate

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 06-14 | Keys live in `/etc/wireguard/*.conf` because `wg-quick` reads them there; no vault. Owner-only modes except the `.new` window (03-04); never committed (`git grep`) or logged | gap (design limit) | Waive: wg-quick has no vault interface (unverified today). Compensating controls: root-only modes, `--pubkey` preferred (G-16) |
| 06-15 | Keys pass through command substitution and a here-string (wgpeer:92), not environment variables. A here-string may use a temp file on older bash (unverified for Fedora's bash) | met (note) | none |
| 06-16 | Root-only access (AC-01); one service | met | none |
| 06-17 | No written rotation guidance for client keys and PSKs | gap (low) | A README line: rotate a peer (remove and add) on a lost device or suspected exposure; yearly look at static PSKs (G-16) |
| 06-19 | GitHub account 2FA type | not checked | Sven confirms a passkey or hardware key on GitHub |
| 06-20 | Account tokens | not checked | Sven confirms fine-grained tokens with an expiry |
| 06-21 | Yearly key and grant review | not checked | Sven records a yearly review date |
| 06-22 | Machine hardening not checked; agent guardrails partial (03-78, 03-79, 03-81, 03-83, 03-84, 03-87) | gap | G-01, G-05, G-13 |
| 06-25 | The script logs no keys. It prints a client config only on an explicit `show`/`qr` | met | none |
| 06-34 | bash and wireguard-tools from Fedora (supported release, unverified) | met | none |
| 06-37 | No framework | n/a | none |
| 06-38 | No packaged dependency with a known vulnerability | n/a | none |
| 06-43 | GitHub plus this local clone. The houndy backup plan is paused (project CLAUDE.md, open items) | gap | Back up the repo outside GitHub (for example a `git bundle` to OneDrive) or waive (G-17) |

## 07 Bugs and vulnerabilities

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 07-01 | No issue template in the repo | gap (low) | `.github/ISSUE_TEMPLATE/bug.md` with the 07-01 fields (G-18) |
| 07-02 | Labels are on GitHub | not checked | Sven creates `bug`, `sev:*` and `security` labels |
| 07-04 | No `SECURITY.md` to send reporters elsewhere | gap | G-18 |
| 07-05 | No bug fix in scope | n/a | none |
| 07-07 | No bug fix in scope | n/a | none |
| 07-08 | No bug fix in scope | n/a | none |
| 07-09 | No bug fix in scope | n/a | none |
| 07-10 | No bug fix in scope | n/a | none |
| 07-11 | No bug fix in scope. Note for G-02: look for other `bash -c` strings (only wgpeer:50 today) | n/a | none |
| 07-12 | No bug fix in scope | n/a | none |
| 07-13 | No bug fix in scope | n/a | none |
| 07-15 | No `SECURITY.md` | gap | `SECURITY.md`: report privately, latest version gets fixes (G-18) |
| 07-16 | The repo is public (README: published). GitHub private vulnerability reporting not checked | not checked | Sven turns on private vulnerability reporting on GitHub |
| 07-17 | No reports yet | n/a | State 7 days in `SECURITY.md` (G-18) |
| 07-18 | No reports yet | n/a | State it in `SECURITY.md` (G-18) |
| 07-19 | No written steps for an exposed key | gap (low) | A README line: on exposure, remove and re-add the peer (new keys), check `wg show` handshakes, then fix the cause (G-16) |
| 07-20 | No packaged dependencies | n/a | none |
| 07-21 | No performance targets | n/a | none |
| 07-22 | No performance targets | n/a | none |

## Summary (00-06)

| Phase | Rows | Met | Gap | n/a | Not checked |
|---|---|---|---|---|---|
| 00 | 14 | 6 | 2 | 6 | 0 |
| 01 | 19 | 8 | 3 | 8 | 0 |
| 02 | 9 | 4 | 2 | 3 | 0 |
| 03 (core + bash) | 33 | 12 | 17 | 4 | 0 |
| 04 | 12 | 3 | 5 | 4 | 0 |
| 05 (core + github-actions) | 25 | 8 | 10 | 6 | 1 |
| 06 | 13 | 4 | 4 | 2 | 3 |
| 07 | 19 | 0 | 4 | 13 | 2 |
| **Total** | **144** | **45** | **47** | **46** | **6** |

Counted by a script over the tables above. The set of IDs matches `applicable-rules.py`'s 144 exactly (`diff` empty). Rows with two statuses are counted under the first one: 03-69 (met in CI) and 05-19 (met in the workflow). Notes count as their status.

## Gap list for stage 4 (fix or waive), security first

| # | Gap | Rules | Severity | Fix | Where it's fixed |
|---|---|---|---|---|---|
| G-01 | Agent can read SSH, cloud and token folders and WireGuard key files | 03-78, 03-05, 06-22 | high | Read and Edit deny rules in user settings (Sven edits) | user settings |
| G-01b | Send-capable and content-fetching connectors are loaded in this coding session | 03-87 | high | Per-project allowlist / deny `mcp__*` for wgpeer | project settings (Sven) |
| G-02 | `--ip` and the sourced settings aren't validated; `WG_IF` in a `bash -c` string | 03-03, 04-30, T02/T03 | medium | Allowlist checks, remove `bash -c`, tests | wgpeer |
| G-03 | `wg0.conf.new` is briefly world-readable during `remove` | 03-04, 03-10 (V13), T01 | medium | `umask 077` at the top of the script | wgpeer |
| G-04 | `remove` has no rollback; a failed `add` after the apply leaves a live peer with no config | 03-06, AC-12 | medium | Roll back both paths; update AC-12 (needs Sven's OK, 07-09) | wgpeer, README |
| G-05 | No blocking push hook; no ask rules on installs; settings writes by shell not blocked | 01-14, 03-81, 03-83, 03-84, 05-08 | medium | Ask rules on install commands; hooks for push and settings writes | user settings; svendahl framework |
| G-06 | No secret scanner in pre-commit or CI | 03-05 | medium | gitleaks, pinned by SHA (05-17); install needs Sven's OK (03-83) | CI, pre-commit |
| G-15 | `actions/checkout@v4` not SHA-pinned; no dependabot, CODEOWNERS or concurrency | 05-16, 05-11, 05-18, 05-24, 05-25 | medium (05-16) / low | Pin the SHA, add `dependabot.yml`, `CODEOWNERS`, `concurrency` | `.github/` |
| G-16 | Keys can't live in a vault with wg-quick; no rotation or exposure steps written | 06-14, 06-17, 07-19 | low | Waive 06-14 with compensating controls; README lines for rotation and exposure | WAIVERS.md, README |
| G-12 | Backups with PSKs pile up with no retention | 03-10 (V13) | low | Keep the last N backups, or accept it in the threat model | wgpeer or THREAT-MODEL.md |
| G-13 | No agent sandbox | 03-79 | low | Turn it on if Windows supports it, otherwise waive | user settings |
| G-F1 | The vendored checker's curl call has no `--globoff`, `--noproxy` or `--` (MEDIUM SSRF, security-guidance, setup step 12) | 03-03 (framework tool) | medium | Fix `C:\svendahl\claude\svendahl\tools\check-citations.py`, then re-run `emit-instructions.py`. Don't edit the vendored copy | **svendahl framework** (follow-up) |
| G-07 | No tests: ACs, threats, malformed input, test-weakening check, coverage measure | 02-04, 02-11, 03-08, 03-71, 03-86, 04-01, 04-10 | medium | bats-core tests with stubbed `wg` and a temp `WG_DIR`; `bats` job in CI; install needs Sven's OK (03-83) | `test/`, CI |
| G-09 | CRLF checkout breaks local shellcheck and bash; no Stop checks; no pre-commit | 03-69, 03-85, 04-09 | medium | `.gitattributes` (`* text=auto eol=lf`), `git add --renormalize .`, then `.claude/svendahl.json` Stop checks | repo |
| G-19 | `.claude/settings.local.json` is ignored only by Sven's global ignore file; the repo has no `.gitignore` | 03-05 (agent preferences kept out of git) | low | `.gitignore` with `.claude/settings.local.json` | repo |
| G-08 | Formatting not enforced; SC1090 exclusion has no reason | 03-70, 03-02, 04-13 | low | `.editorconfig`, `shfmt -w`, `shfmt -d` in CI, a reason on the disable comment | wgpeer, CI |
| G-10 | Problem: cost is `[NEEDS CLARIFICATION]`; no outcome or success measure | 01-17 | low | Sven answers; add an outcome line | README |
| G-11 | ACs confirmed in one answer, not one by one | 01-23 | low | Confirm each, or waive with a reason | README / WAIVERS.md |
| G-14 | No version, tag or changelog; no commit-message convention check | 05-01, 05-02, 05-04, 05-36 | low | `CHANGELOG.md`, a tag by hand, `--version` | repo |
| G-17 | No backup of the repo outside GitHub | 06-43 | low | `git bundle` to OneDrive, or waive | houndy |
| G-18 | No `SECURITY.md` or issue template | 07-01, 07-04, 07-15, 07-17, 07-18 | low | `SECURITY.md` and `.github/ISSUE_TEMPLATE/bug.md` | repo |
| G-20 | `WAIVERS.md` missing; svendahl files uncommitted | 00-01, 00-17 | low | Create with the stage 4 waivers; commit in the stage 5 batch | repo |

**For Sven to check on GitHub or his accounts (not gaps yet):** 05-12 Dependabot alerts, 05-19 default token read-only, 06-19 2FA type, 06-20 token type, 06-21 yearly review, 07-02 labels, 07-16 private vulnerability reporting.

## Judgement points (not gaps)

- **J-1 (00-25, profiles.md §1 question 2):** the VPN that wgpeer edits is used by family devices (README:20, T03). The record answers Q2 "no" because only the operator runs the tool and an outage is short and fixed from the backup (Q1, low). profiles.md: "When in doubt, choose the higher profile." Sven: confirm lite, or move to standard.
- **J-2 (03-72):** the script is 173 lines. G-02 to G-04 will likely push it past ~200 lines. Decide before stage 5 whether wgpeer stays bash (with a reason, as a waiver) or moves to Python.

## Nothing changed

This review wrote only this file. Nothing was fixed, committed or pushed.

## Sven's decisions (stage 4 input, 2026-12-23)

Asked as four multi-select questions (review.md step 6). Sven ticked **fix** for every group:

- Guardrails: G-01, G-01b, G-05, G-13 (G-13: turn on the sandbox if Windows supports it, otherwise a waiver, as the option said).
- Script: G-02, G-03, G-04 (changes AC-12, so the AC change needs its own approval line, 07-09), G-06 (installing gitleaks needs his OK, 03-83).
- Tests and CI: G-07, G-09 + G-19, G-08, G-15.
- Documents and process: G-10 + G-11, G-14 + G-18, G-16 + G-12 (06-14 itself becomes a waiver: wg-quick has no vault interface), G-17 + G-20.
- G-F1 (checker SSRF): fixed in the svendahl framework repo, not here.
- Open: J-1 (profile lite vs standard) and J-2 (bash vs Python past ~200 lines) were not asked yet.

Nothing has been fixed yet. Stage 4/5 plans the batch: one branch, one PR, a commit per gap (00-18).

## Addendum: stage 5 batch and what it leaves for later (2026-12-23)

J-1 was answered **standard** and J-2 **keep bash + waiver 03-72** (Sven, 2026-12-23). The batch on
branch `svendahl/stage5-batch` fixes G-02 to G-20 in the repo (plan:
`docs/plans/2026-12-23-stage5-batch.md`); G-01, G-01b, G-05, G-13 and Q7 are steps in Sven's own
settings, and G-F1 and G-F2 are framework follow-ups. By Sven's scope choice the batch does only
what a Standard merge needs.

**The 36 Standard-only rules** (`applicable-rules.py --profile standard` minus `--profile lite`,
triggers `secrets`, stacks `bash, github-actions`, run 2026-12-23), sorted by where they stand:

| State | Rules |
|---|---|
| Met in this batch | 01-18, 01-20, 01-24, 01-28, 02-06, 02-07 (SPEC.md); 03-105 (traceability) |
| Met when this PR merges | 03-73 (`Refs:` per commit; `Implements:`/`Design:` in the PR text), 03-74 to 03-76 (`/svendahl review change`), 04-12 (diff-cover lists uncovered changed lines) |
| Partly met | 01-09 (the plan has a Layers line; no separate inventory); 01-19 (QR-01 to QR-03, without performance numbers) |
| Deferred to a second PR | 00-08, 02-03, 02-10, 02-17, 02-22, 03-92, 03-106, 04-11, 04-14, 04-18, 04-23, 05-37 to 05-40 |
| To decide in the second PR (may be n/a: no network calls, no deployed service, no live users beyond the operator) | 02-18, 02-20, 04-19, 04-31, 06-08, 06-46, 07-06 |

**Follow-ups** (not in this batch):

- GitHub Actions workflow lockfile in place of SHA pins (needs a `gh` extension, a new tool: 03-83).
- release-please (05-03) in place of the hand-kept CHANGELOG.md (Q6).
- G-F1: the vendored `tools/svendahl/check-citations.py` SSRF (plus curl globbing, proxy and
  curlrc, and IDN host findings) is fixed in the framework repo and re-vendored.
- G-F2: the template `svendahl-plans.yml` should ignore renames, check only added or changed plans,
  and run the base branch's checker; `/tools/svendahl/` goes into CODEOWNERS.
- Framework gap: `stacks/bash.md` names no coverage tool (this batch uses kcov + diff-cover).
- bats-support and bats-assert were not adopted (plain assertions); kcov comes from the Ubuntu
  package, not pinned.
