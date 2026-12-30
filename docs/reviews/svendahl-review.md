# svendahl project review: wgpeer

- **Date:** 2026-12-23 (scan by `/svendahl modernize detailed`, step 1)
- **svendahl version:** 0.2.0 (`tools/svendahl/VERSION`)
- **Commit reviewed:** 944ed94 (main, after pull request 6)
- **Profile and triggers:** lite; secrets; stacks bash, github-actions (01-requirements/SPEC.md)
- **Rules:** 144, from `applicable-rules.py --profile lite --triggers secrets --stacks bash,github-actions`
- **Baseline:** approved by Steven Lindahl, 2026-12-23 (SPEC.md approval record)

Status: **met** (with evidence), **gap** (with the fix; G = this repo, W = the workspace or the
account, outside this repo), **n/a** (why), **process** (a rule for future work; the gate or
habit that covers it, no case yet). "verified" = checked on this machine or on GitHub today;
"unverified" = not checked.

## Checks run (04-08)

| Command | Result |
|---|---|
| `shellcheck -x --severity=warning wgpeer` | exit 0 |
| `shellcheck -x --severity=style wgpeer` | exit 1: one note, SC2012 at wgpeer:103 (`ls -t` to pick the backup) |
| `bash -n wgpeer` | exit 0 |
| `shfmt -d wgpeer` | exit 1 (not formatted; first hunk at line 4) |
| `emit-instructions.py --check` (lite, secrets, bash, github-actions) | 7 files, drift 0 |
| `sha256sum` vendored vs framework `check-citations.py` | identical (160f5f1e646c169c...) |
| `git log -p --all` grep for a WireGuard `PrivateKey = <44 chars>` | 0 hits in 25 commits |
| `gh api repos/.../actions/permissions/workflow` | `default_workflow_permissions: read` |
| `gh api repos/...` `security_and_analysis` | secret scanning and push protection on; Dependabot security updates off |
| `gh api repos/.../vulnerability-alerts` | 404 (Dependabot alerts off) |
| `gh api repos/.../private-vulnerability-reporting` | `enabled: false` |
| `gh label list` | default labels only; no `sev:*`, no `security` |
| `gh auth status` | OAuth token (`gho_`), scopes gist, read:org, repo, workflow |
| `wc -l wgpeer` | 172 lines |

## 00 Governance

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 00-01 | no `docs/WAIVERS.md` | gap G17 | create it with the first waiver |
| 00-02 | no waivers yet | n/a | — |
| 00-03 | first review; no gap is two quarters old | n/a | — |
| 00-06 | this file is the first adherence record | met | next review by 2027-03-31 |
| 00-14 | Definition of Ready: problem in SPEC; ACs approved but their Source column still reads `inferred` | gap G15 | set each AC's source to `Steven Lindahl (2026-12-23)` |
| 00-15 | Definition of Done: no AC or misuse case has a test | gap G9 | bats suite |
| 00-16 | SPEC, FUNCTIONAL, one-page threat model only; no Standard documents | met | — |
| 00-17 | code, CI and process documents in git | met | — |
| 00-18 | this batch: one branch, one pull request | process | — |
| 00-20 | approver review + CI + independent review per merge | process | — |
| 00-21 | AGENTS.md, CLAUDE.md, overlay section 1 | met | — |
| 00-25 | SPEC.md profile record; floor `lite` in `.claude/settings.json` matches | met | — |
| 00-26 | no conflicting layers found | met | — |
| 00-27 | roles in SPEC.md and overlay | met | — |

## 01 Planning and requirements

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 01-01, 01-02, 01-03, 01-04, 01-06, 01-15 | plan gate (`require-sources-checked.js`, plugin enabled, `enforce`) | process | the batch plan follows them |
| 01-05 | `.claude/settings.json` `defaultMode: plan` | met | — |
| 01-07 | Lite: `n/a` allowed when no quote supports a decision | process | — |
| 01-08 | existing project, no build-vs-buy decision | n/a | — |
| 01-10 | SPEC Dependencies section with reasons | met | — |
| 01-12 | no API, model or quota use | n/a | — |
| 01-14 | user ask rules on `git push` (verified in `~/.claude/settings.json`) | met | (blocking hook: W3) |
| 01-16 | generated AGENTS.md block, drift 0 | met | — |
| 01-17 | Problem is in SPEC; no outcome or success measure | gap G15 | add one line: outcome and how it is checked |
| 01-21 | provenance on every AC; approval recorded, source column not updated | gap G15 | as 00-14 |
| 01-22 | Lite short form, stated in each plan | process | — |
| 01-23 | SPEC approval record lists AC-01 to AC-15 | met | — |
| 01-25 | SPEC states no performance target | n/a | — |
| 01-26 | no external API or model | n/a | — |

## 02 Design

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 02-01 | SPEC, FUNCTIONAL, THREAT-MODEL present | met | — |
| 02-02 | each change updates them (habit) | process | — |
| 02-04 | no tests | gap G9 | a bats test per AC, named `AC-xx` |
| 02-05 | misuse cases M1 to M3 in SPEC | met | — |
| 02-09 | no ADRs | n/a | — |
| 02-11 | T01 to T03 have no tests | gap G9 | a bats test per threat |
| 02-12 | the threat model changes with design changes (this batch changes it) | process | — |
| 02-16 | baseline approved 2026-12-23 | met | — |
| 02-19 | no data store; `list` reads one small file | n/a | — |

## 03 Implementation

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 03-01 | — | process | — |
| 03-02 | short functions; `cmd_remove`'s awk program is one dense line (wgpeer:140) | met (note) | reformat with G11 |
| 03-03 | settings file sourced with no owner or mode check (wgpeer:14, T01); `--ip` only checked for duplicates (wgpeer:88, T03); `WG_IF` interpolated into `bash -c` (wgpeer:50) | **gap G1, G2** | refuse a settings file not owned by root or writable by group/others; validate `WG_IF`; `--ip` must be in the server /24, .2 to .254, not the server's own address |
| 03-04 | `remove` writes `wg0.conf.new` (holds the server private key) under the caller's umask; `umask 077` is set only in `add` (wgpeer:107, 144) | **gap G3** | `umask 077` at the top of the script |
| 03-05 | no keys in history (0 hits); GitHub secret scanning and push protection on | met | — |
| 03-06 | `remove` doesn't roll back a failed apply (wgpeer:146); `add` picks its backup with `ls -t` (wgpeer:103, SC2012) | **gap G4** | keep the backup path in a variable; restore it on a failed apply in both commands |
| 03-07 | no package dependencies | met | — |
| 03-08 | each batch commit shows its check output | process | — |
| 03-10 | `secrets` names ASVS V11 and V13; THREAT-MODEL section 4 wrongly says ASVS is not needed at Lite (written by initialize) | **gap G5** | a short V11/V13 table in THREAT-MODEL section 4 |
| 03-11 | bash and wireguard-tools from Fedora (supported) | met (unverified on chopvpn today) | — |
| 03-67 | wgpeer:1 and :4 | met | — |
| 03-68 | ShellCheck at style severity: only SC2012 | met | — |
| 03-69 | CI `shellcheck -x --severity=warning` | met | — |
| 03-70 | `shfmt -d` exit 1 | gap G11 | `shfmt -w`; add to stop check and CI |
| 03-71 | no bats tests | gap G9 | as 02-04 |
| 03-72 | 172 lines, no data structures; G1 to G4 will add lines | met (watch) | see G19 |
| 03-77 | (a) independent review and (b) approver OK per merge | process | this batch's review round |
| 03-78 | user deny rules cover `.env*`, `*.pem`, `*.key`, credentials; not `~/.ssh`, `~/.oci`, token stores (verified) | gap W1 | workspace |
| 03-79 | native Windows: no sandbox | gap W2 | workspace (WSL2 plan, overlay section 6) |
| 03-80 | agent runs as `sven` (verified `whoami`), no service account | met | — |
| 03-81 | ask rules on push; no blocking hook for other forms | gap W3 | workspace |
| 03-83 | no ask rules on installs | gap W4 | workspace |
| 03-84 | deny rules on settings files (committed); no `blockWritesOutsideWorkingDirectories`, no managed settings | gap W5 | workspace |
| 03-85 | `.claude/svendahl.json` shellcheck stop check, approved (verified `approve.js --show`) | met | add shfmt with G11 |
| 03-86 | no test-weakening check | gap W6 | workspace |
| 03-87 | send-capable MCP servers (Gmail, Microsoft 365) are connected in this coding session (verified from the session's tool list) | gap W7 | workspace: turn them off for code sessions |
| 03-88 | plugin `audit-approval.js` | met | — |
| 03-89 | plugin hook, `enforce` | met | — |
| 03-91 | committed `defaultMode: plan` | met | — |
| 03-107, 03-108, 03-110 | no performance work, no queries, no async paths | n/a | — |
| 03-111 | no network calls | n/a | — |

## 04 Testing

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 04-01, 04-02 | no tests | gap G9 | bats suite |
| 04-03 | — (stubbed `wg`, temp dir, fixed date) | gap G9 | build the suite hermetic |
| 04-04, 04-06, 04-07, 04-13 | no tests yet | process | — |
| 04-05 | no paid or live calls | n/a | — |
| 04-08 | this report | met | — |
| 04-09 | stop check; CI on push and pull request | met | — |
| 04-10 | Lite: coverage measured, no gate; nothing measured | gap G10 | measure (kcov, a new dependency) or waive |
| 04-30 | `--ip` hostile input accepted | gap G2 | as 03-03, with tests |

## 05 Release and supply chain

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 05-01, 05-36 | no version, no tag (`git tag` empty) | gap G16 | tag `v0.1.0` at the first release |
| 05-02 | `chore:` on b84d511; earlier pull request titles follow it | met | — |
| 05-03 | Lite: tag by hand | n/a | — |
| 05-04 | no CHANGELOG.md | gap G16 | Keep a Changelog 1.1.0 file |
| 05-05 | tag only from green main | process | — |
| 05-07, 05-10, 05-13, 05-14 | no package dependencies or lockfile ecosystem | n/a | — |
| 05-08 | — | process | bats-core needs approval (G9) |
| 05-09, 05-15 | actions/checkout is maintained | met | — |
| 05-11, 05-18 | no `.github/dependabot.yml` | gap G13 | weekly `github-actions` updates |
| 05-12 | Dependabot alerts off (404) | gap G8 | turn on (GitHub setting) |
| 05-16 | `actions/checkout@v4` (tag, not SHA) | gap G12 | pin to a full SHA with the version comment |
| 05-17 | ShellCheck from `apt-get` (unpinned) | gap G12 | pin ShellCheck to a version with a checksum |
| 05-19 | `permissions: contents: read`; repo default read (verified) | met | — |
| 05-20 | no `${{ github.event... }}` in `run:` | met | — |
| 05-21 | no `pull_request_target` | met | — |
| 05-22 | no secrets in CI | met | — |
| 05-23 | `ubuntu-latest` | met | — |
| 05-24 | no CODEOWNERS | gap G14 | `.github/CODEOWNERS` for `.github/` |
| 05-25 | `timeout-minutes: 5`; no `concurrency` | gap G12 | add `concurrency` |

## 06 Operate (only the rules without `deployed`)

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 06-14 | keys stay in root-only `/etc/wireguard` by WireGuard's design; client config 600; `.new` file not owner-only | gap G3 | as 03-04 |
| 06-15 | no secret passes through the environment | met | — |
| 06-16 | root only | met | — |
| 06-17 | no rotation steps written down | gap G6 | README: rotate a peer key (remove + add) and the server key |
| 06-19 | GitHub 2FA type not checked | gap W8 (unverified) | Sven checks for a passkey |
| 06-20 | `gh` uses an OAuth token with `repo` scope, no expiry | gap W9 | workspace |
| 06-21 | no record of a yearly key and grant review | gap W10 | workspace |
| 06-22 | houndy disk encryption and lock not checked | gap W11 (unverified) | workspace |
| 06-25 | wgpeer logs nothing; keys printed only by `show`/`qr` on request | met | — |
| 06-34, 06-37, 06-38 | Fedora packages, nightly updates on chopvpn (CLAUDE.md) | met (unverified today) | — |
| 06-43 | repos backed up only on GitHub; houndy backup paused | gap W12 | workspace |

## 07 Bugs and vulnerabilities

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 07-01, 07-05 | issues enabled | met | — |
| 07-02 | no `sev:*` or `security` labels | gap G18 | create the labels (GitHub) |
| 07-04, 07-07 to 07-13, 07-18 to 07-22 | no bug yet; mode `fix` covers them | process | — |
| 07-15 | no SECURITY.md | gap G7 | add it |
| 07-16 | public repo, private vulnerability reporting off | gap G7 | turn it on (GitHub setting) |
| 07-17 | — | gap G7 | SECURITY.md states 7 days |

## Totals

144 rules: gaps in 39 rows (18 repo gaps G1 to G18, plus G19 below; 12 workspace gaps W1 to
W12); the rest met, n/a or process.

## Gap list (security first)

| Gap | Rules | What | Recommendation |
|---|---|---|---|
| G1 | 03-03 (T01) | settings file sourced as root without owner or mode check; `WG_IF` unchecked in `bash -c` | fix |
| G2 | 03-03, 04-30 (T03) | `--ip` not validated | fix |
| G3 | 03-04, 06-14 (T02) | `wg0.conf.new` written under the caller's umask | fix |
| G4 | 03-06 | no rollback on a failed `remove`; backup picked with `ls -t` | fix |
| G5 | 03-10 | no ASVS V11/V13 check; THREAT-MODEL section 4 wrong | fix |
| G6 | 06-17 | key rotation not documented | fix |
| G7 | 07-15, 07-16, 07-17 | no SECURITY.md; private vulnerability reporting off | fix |
| G8 | 05-12 | Dependabot alerts off | fix |
| G9 | 00-15, 02-04, 02-11, 03-71, 04-01, 04-02, 04-03, 04-30 | no tests (bats-core, a new dependency) | fix |
| G10 | 04-10 | coverage not measured | waive 6 months (kcov is heavy for one script; every AC and threat has a named test instead) |
| G11 | 03-70 | not shfmt-formatted | fix |
| G12 | 05-16, 05-17, 05-25 | checkout not SHA-pinned; ShellCheck unpinned; no `concurrency` | fix |
| G13 | 05-11, 05-18 | no Dependabot config | fix |
| G14 | 05-24 | no CODEOWNERS | fix |
| G15 | 00-14, 01-17, 01-21 | AC sources still `inferred`; no outcome line | fix |
| G16 | 05-01, 05-04, 05-36 | no CHANGELOG, no version tag | fix (CHANGELOG now; tag `v0.1.0` after the merge) |
| G17 | 00-01 | no WAIVERS.md | fix (with the first waiver) |
| G18 | 07-02 | no severity and security labels | fix |
| G19 | 03-72 | G1 to G4 will likely take the script past about 200 lines | keep bash; record a waiver if it passes 200 |
| W1 to W12 | 03-78, 03-79, 03-81, 03-83, 03-84, 03-86, 03-87, 06-19 to 06-22, 06-43 | workspace and account guardrails (overlay section 5 already lists most as missing) | waive for wgpeer until 2027-03-31; fix them in a separate workspace session |

## Decisions (filled in at the fix-or-waive stop)

Decided by Steven Lindahl, 2026-12-23: every recommendation above accepted.

| Gap | Decision | Date |
|---|---|---|
| G1 to G9, G11 to G18 | fix in the modernize batch; bats-core approved as a new dependency (G9, 05-08) | 2026-12-23 |
| G10 | waive until 2027-06-30 ([WAIVERS.md](../WAIVERS.md)) | 2026-12-23 |
| G19 | keep bash; waiver row if the script passes 200 lines | 2026-12-23 |
| W1 to W12 | waive until 2027-03-31; fix in a separate workspace session | 2026-12-23 |

## Review round (modernize step 5, base 944ed94, head c6f5510, 2026-12-30)

Five reviewers: svendahl conformance and security, pr-review-toolkit code, silent-failure and
test-coverage. Decided by Steven Lindahl, 2026-12-30: fix 1 to 6 in this batch (commit 84ede8b);
keep a97f4ee (the SC2337 fix, outside the plan) as approved unplanned scope; 7 becomes G20 to G28
for the next batch.

| # | Finding | Decision |
|---|---|---|
| 1 | `apply` lost a failed `wg-quick strip`; empty input to syncconf drops every peer; strip ignored `WG_DIR` (new threat T04) | fixed |
| 2 | `bak=$(backup)` ran with `set -e` off, so a failed copy went unnoticed (regression from G4) | fixed |
| 3 | `grep -qx` treated a peer name as a pattern (`a.b` matched `axb`) | fixed |
| 4 | AC-08 said "the newest backup" | reworded |
| 5 | two tests could read the host's `/etc/wgpeer.conf`; one wrote `/tmp/x` | fixed |
| 6 | no test of what was applied, of a peer after the removed one, or of a newline in `--pubkey` | tests added |
| 7 | the smaller items below | next batch |

| Gap | Rule | Finding (next batch) |
|---|---|---|
| G20 | 03-06 | `roll_back` restores the file but doesn't re-apply it |
| G21 | 03-06 | a settings file whose last command fails exits with no message |
| G22 | 03-06 | a failure after the peer is live (server key, client config write) gives no message |
| G23 | 03-06 | `list` shows every peer as `never` when `wg show` fails |
| G24 | 03-06 | the `remove` prompt exits silently with no terminal |
| G25 | 03-06 | `show` and `qr` report any failure as "no saved config" |
| G26 | 03-04 | `WG_DIR` gets no owner or mode check (the `.new` file and backups have fixed names) |
| G27 | 03-06 | no lock; two runs in one second share a backup name |
| G28 | 03-03 | a missing value after `--pubkey` or `--ip` exits silently; `remove` ignores unknown arguments |
