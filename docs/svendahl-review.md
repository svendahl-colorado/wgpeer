# wgpeer: svendahl project review

- **Date:** 2026-12-17 (first review, right after `/svendahl setup`)
- **svendahl:** framework commit `fface55` (2026-12-17); vendored checker `svendahl 0.1.0`
- **Profile:** lite. **Triggers:** secrets. **Stacks:** bash, github-actions. **Overlay:** personal
  (`notes/engineering-standards/overlay-personal.md`)
- **Rules:** 144, from `applicable-rules.py --profile lite --triggers secrets --stacks bash,github-actions`
- **Reviewer:** Claude (Opus 5.5), in the same session as setup. This is not a fresh-context review.

Statuses: **met** (with evidence), **gap** (with the fix), **n/a** (with the reason), **not checked** (needs
something this review didn't run or can't see).

## Summary

| Phase | Rules | Met | Gap | n/a | Not checked |
|---|---|---|---|---|---|
| 00 Governance | 14 | 7 | 2 | 5 | 0 |
| 01 Planning | 19 | 4 | 3 | 12 | 0 |
| 02 Design | 9 | 3 | 3 | 3 | 0 |
| 03 Implementation | 33 | 12 | 11 | 9 | 1 |
| 04 Testing | 12 | 1 | 4 | 7 | 0 |
| 05 Release and supply chain | 25 | 6 | 10 | 8 | 1 |
| 06 Operate | 13 | 3 | 3 | 2 | 5 |
| 07 Bugs and vulnerabilities | 19 | 0 | 5 | 14 | 0 |
| **Total** | **144** | **36** | **41** | **60** | **7** |

Many n/a rows are process rules that start with the next plan, change, bug or release. They aren't
exemptions.

## Commands run (04-08)

```text
$ shellcheck -x --severity=warning wgpeer                 -> exit 0, no findings
$ bash -n wgpeer                                          -> exit 0
$ python -I .../tools/emit-instructions.py --project . --profile lite --triggers secrets --stacks bash,github-actions --check
checked 7 files, drift 0                                  -> exit 0
$ sha256sum tools/svendahl/check-citations.py <framework>/tools/check-citations.py
541bf107...637aa (both; matches the stamp in tools/svendahl/VERSION)
$ wc -l wgpeer                                            -> 172
$ git log --oneline                                       -> 750b4f5 Add CI: ..., db4cabf Initial release: ...
$ git tag                                                 -> (none)
$ gh api repos/svendahl-colorado/wgpeer --jq '{visibility,security_and_analysis}'
visibility public; secret_scanning enabled; push_protection enabled; dependabot_security_updates disabled
$ gh api repos/svendahl-colorado/wgpeer/vulnerability-alerts -i -> HTTP 404 (Dependabot alerts off)
$ gh api repos/svendahl-colorado/wgpeer/private-vulnerability-reporting -> {"enabled":false}
```

## Profile record check (00-25)

Still right. The code is a root-run, hand-started tool. It handles keys (`secrets`), has no network
service, no other users and no packages published. The README record and the committed floor
(`SVENDAHL_PROFILE=lite`) match. The overlay's profiles table already lists wgpeer as lite/secrets.

## 00 Governance

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 00-01 | `WAIVERS.md` exists, from the template | met | |
| 00-02 | no waivers yet | n/a | |
| 00-03 | first review; no gap is older than two checks | n/a | |
| 00-06 | this file records met/gap counts per phase | met | re-run each quarter (next by 2027-03-31) |
| 00-14 | all 8 ACs are `inferred by Claude` | gap | confirm the ACs (01-23) before the next change is built |
| 00-15 | no merge since adoption | n/a | applies at the first merge |
| 00-16 | Lite set present: README (spec and design), THREAT-MODEL.md, WAIVERS.md; no SPEC/DESIGN | met | |
| 00-17 | the setup files are not committed (`git status`: README.md modified, 10 new files) | gap | commit the setup files |
| 00-18 | no branch work since adoption | n/a | |
| 00-20 | no change approved since adoption | n/a | |
| 00-21 | AGENTS.md (generated) and overlay section 1 (AI use) | met | |
| 00-25 | README profile record; floor `lite` in `.claude/settings.json` | met | |
| 00-26 | personal overlay read for this review; no conflicting layers found | met | |
| 00-27 | README "Roles" line names Steven Lindahl for all three roles | met | |

## 01 Planning

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 01-01 | no plan since adoption | n/a | applies to the first plan |
| 01-02 | no external API | n/a | |
| 01-03 | no plan yet; the plugin hook gates ExitPlanMode (overlay section 5) | n/a | |
| 01-04 | no plan yet | n/a | |
| 01-05 | `.claude/settings.json`: `permissions.defaultMode: plan` | met | the VS Code extension ignores this (overlay row 41) |
| 01-06 | no plan yet | n/a | |
| 01-07 | no plan yet | n/a | |
| 01-08 | existing tool, no build-vs-buy decision pending | n/a | |
| 01-10 | README "Dependencies": bash, wireguard-tools, qrencode, each with a reason | met | |
| 01-12 | no model or API calls | n/a | |
| 01-14 | git-push ask rules are in user settings; the blocking hook for other push forms is **missing** (overlay section 5, checked 2026-12-04, not re-checked) | gap | user-level: add the blocking push hook (overlay item, all repos) |
| 01-15 | no plan yet | n/a | |
| 01-16 | `emit-instructions.py --check`: drift 0; checker hash matches | met | |
| 01-17 | README "Problem": who, evidence, cost. No outcome or success measure | gap | add one line: outcome and how success is checked |
| 01-21 | every AC carries `inferred by Claude (2026-12-17)` | met | |
| 01-22 | no plan yet | n/a | |
| 01-23 | ACs not confirmed by the product owner | gap | Steven confirms or edits AC-01 to AC-08 one by one |
| 01-25 | README states no performance target | n/a | |
| 01-26 | no external API or model | n/a | |

## 02 Design

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 02-01 | README (Lite spec and design) and THREAT-MODEL.md (secrets) exist | met | |
| 02-02 | docs written 2026-12-17 against the current script | met | |
| 02-04 | no tests exist; README AC table says "none yet" | gap | bats-core tests named `ac01_...` to `ac08_...` (03-71) |
| 02-05 | THREAT-MODEL.md section 2 lists misuse cases (writable config, bad `--ip`, keys on disk, failed apply) | met | |
| 02-09 | no ADRs | n/a | |
| 02-11 | T01 to T03 have no tests | gap | one test each (`t01_...` to `t03_...`) |
| 02-12 | no design change since the threat model | n/a | |
| 02-16 | the code predates the design; THREAT-MODEL.md is a draft, "not yet reviewed" | gap | the approver reviews and approves the threat model and README design (record the date in THREAT-MODEL.md section 5) |
| 02-19 | no data store; reads one small config file | n/a | |

## 03 Implementation

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 03-01 | no conflicts found | n/a | |
| 03-02 | small named functions, no dead code. Note: the `remove` awk program is one dense line (`wgpeer` `cmd_remove`) | met | optional: split the awk program over lines |
| 03-03 | `--ip` is written into `wg0.conf` after a duplicate check only (`cmd_add`); name and pubkey are regex-checked | gap | validate `--ip` as an address inside the server's /24, fail closed (also T02, 04-30) |
| 03-04 | root required (`preflight`); client configs under `umask 077`; CI `permissions: contents: read` | met | |
| 03-05 | no keys in the repo; GitHub secret scanning and push protection on (gh api); secret-guard hook (overlay) | met | |
| 03-06 | `add` rolls back on a failed apply; `remove` does not, it only prints where the backup is | gap | make `remove` restore the backup and exit non-zero when `apply` fails |
| 03-07 | no dependencies added | met | |
| 03-08 | no change since adoption | n/a | |
| 03-10 | the `secrets` trigger brings ASVS V11 and V13; no checklist of those items | gap | list the V11/V13 items that apply, with status, in THREAT-MODEL.md section 4 |
| 03-11 | supported bash and wireguard-tools versions on the target server not checked | not checked | check the versions on the server at the next plan |
| 03-67 | `wgpeer` line 1 `#!/usr/bin/env bash`, line 4 `set -euo pipefail` | met | |
| 03-68 | ShellCheck clean at warning level (exit 0) | met | |
| 03-69 | CI job runs `shellcheck -x --severity=warning wgpeer` | met | |
| 03-70 | no shfmt config or check | gap | add `shfmt -d` to CI and the stop checks (approval for the new tool, 03-83) |
| 03-71 | no bats-core tests | gap | add bats-core tests with stubbed `wg`/`wg-quick` (the README says the stubs exist from earlier testing) |
| 03-72 | 172 lines, no data structures beyond awk | met | watch: near the 200-line mark |
| 03-77 | no merge since adoption | n/a | at the first merge: fresh-context review plus the approver's OK naming it |
| 03-78 | user deny rules: `~/.ssh`, `~/.oci` and token stores **missing** (overlay section 5, 2026-12-04, not re-checked) | gap | user-level: add the missing deny rules |
| 03-79 | native Windows, no sandbox (overlay: WSL2 move decided, not set up) | gap | user-level: WSL2 sandbox (overlay section 6) |
| 03-80 | runs as Sven's interactive account | met | |
| 03-81 | blocking push hook missing (see 01-14) | gap | as 01-14 |
| 03-83 | no package manager in this repo | n/a | |
| 03-84 | repo deny rules on both settings files are committed (not yet committed to git); managed settings and ConfigChange hook **missing** (overlay) | gap | user-level: managed settings, `blockWritesOutsideWorkingDirectories`, ConfigChange hook |
| 03-85 | `.claude/svendahl.json` has `shellcheck` and `bash -n` (both ran, exit 0); not yet approved | gap | Steven runs `node "<framework root>/hooks/approve.js" "<project>"` |
| 03-86 | no tests exist yet | n/a | applies once bats tests exist |
| 03-87 | this session had send-capable connectors loaded (Gmail `send_message`, Outlook `outlook_send_mail`) and content fetchers; no per-project allowlist | gap | per-project MCP allowlist that leaves out send-capable and fetching servers in coding sessions |
| 03-88 | the plugin's audit-approval hook (overlay); this review ran after the approver's OK | met | |
| 03-89 | plugin hook `require-sources-checked.js`; `SVENDAHL_STANDARDS=enforce` | met | |
| 03-91 | `defaultMode: plan` committed (pending commit) | met | |
| 03-107 | no performance change | n/a | |
| 03-108 | no performance change | n/a | |
| 03-110 | no queries or async paths | n/a | |
| 03-111 | no network calls (wg commands are local) | n/a | |

## 04 Testing

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 04-01 | no automated tests at all | gap | bats-core suite (03-71) |
| 04-02 | no change since adoption | n/a | |
| 04-03 | no tests yet | n/a | stub `wg`, `wg-quick`, `date` in tests; never touch a real interface |
| 04-04 | no tests yet | n/a | |
| 04-05 | no tests yet | n/a | |
| 04-06 | no tests yet | n/a | |
| 04-07 | no tests yet | n/a | |
| 04-08 | this review shows the commands and output | met | |
| 04-09 | CI runs on every push; no pre-commit fast checks; stop checks not yet approved | gap | approve the stop checks (03-85); optional pre-commit with the same two commands |
| 04-10 | Lite: measured, no gate. Nothing measured | gap | measure coverage once tests exist (for example kcov with bats) |
| 04-13 | no exclusions | n/a | |
| 04-30 | `--ip` not validated; no hostile-input tests | gap | as 03-03, plus tests with bad names, keys and addresses |

## 05 Release and supply chain

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 05-01 | no version, no tag | gap | tag the current release `v0.1.0` (or `v1.0.0`) by hand |
| 05-02 | commits "Initial release: ..." and "Add CI: ..." are not Conventional Commits | gap | use `feat:`/`fix:`/`ci:`/`docs:` from now on |
| 05-03 | Lite: a hand tag is enough | n/a | |
| 05-04 | no CHANGELOG.md | gap | add CHANGELOG.md (Keep a Changelog 1.1.0) with a Security section |
| 05-05 | no release since adoption | n/a | |
| 05-07 | no package ecosystem, no lockfile | n/a | |
| 05-08 | no installs | n/a | |
| 05-09 | wireguard-tools is the official tooling | met | |
| 05-10 | no package dependencies | n/a | |
| 05-11 | no `.github/dependabot.yml` (the github-actions ecosystem applies) | gap | add dependabot.yml for `github-actions`, weekly, grouped |
| 05-12 | Dependabot alerts off (HTTP 404), security updates disabled (gh api) | gap | turn both on in the repo settings |
| 05-13 | no pip or npm ecosystem | n/a | |
| 05-14 | nothing deployed | n/a | |
| 05-15 | wireguard-tools and actions/checkout are maintained | met | |
| 05-16 | `uses: actions/checkout@v4` is a tag, not a SHA (`ci.yml`) | gap | pin to the full commit SHA with the version in a comment |
| 05-17 | no scanner actions used | n/a | |
| 05-18 | no Dependabot `github-actions` updates | gap | as 05-11 |
| 05-19 | workflow top-level `permissions: contents: read`; the repository's default token setting was not read | not checked | check Settings > Actions > Workflow permissions is read-only |
| 05-20 | no `${{ github.event... }}` in `run:` | met | |
| 05-21 | triggers are `push` and `pull_request` only | met | |
| 05-22 | no secrets used in CI | met | |
| 05-23 | `runs-on: ubuntu-latest` | met | |
| 05-24 | no CODEOWNERS | gap | add `.github/CODEOWNERS` covering `.github/workflows/` and `dependabot.yml` |
| 05-25 | `timeout-minutes: 5` present; no `concurrency` | gap | add a `concurrency` group |
| 05-36 | Lite: a tag and the changelog. Neither exists | gap | as 05-01 and 05-04 |

## 06 Operate

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 06-14 | keys live in root-only files under `/etc/wireguard` (wg-quick's design), not a secrets store | gap | record a waiver: WireGuard reads its keys from its own config; compensating control: root-only files, `--pubkey` preferred |
| 06-15 | keys are in files, never in environment variables | met | |
| 06-16 | root-only access (`preflight`, `umask 077`) | met | |
| 06-17 | no rotation note | gap | README or a short RUNBOOK line: rotate a client by `remove` then `add --pubkey`; rotate on suspected exposure |
| 06-19 | GitHub account 2FA type not checked | not checked | Steven confirms a passkey or hardware key on GitHub |
| 06-20 | `gh` token type and expiry not checked | not checked | Steven confirms a fine-grained, expiring token |
| 06-21 | no review log seen | not checked | yearly key and grant review (all repos) |
| 06-22 | development machine hardening not checked here | not checked | covered by the personal overlay's development-machine items |
| 06-25 | the script logs nothing; `show`/`qr` print a client config to the root terminal by design | met | |
| 06-34 | server bash and wireguard-tools versions not read | not checked | as 03-11 |
| 06-37 | no framework | n/a | |
| 06-38 | no dependency alerts possible while alerts are off (see 05-12) | n/a | |
| 06-43 | a local clone on the development machine and GitHub; that machine's backup plan is paused | gap | include the repos in the development machine's backup when it restarts |

## 07 Bugs and vulnerabilities

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 07-01 | no issue template | gap | add `.github/ISSUE_TEMPLATE/bug.md` |
| 07-02 | default labels only | gap | add `sev:*` and `security` labels |
| 07-04 | no SECURITY.md telling reporters not to file public issues | gap | as 07-15 |
| 07-05 | no fix PR yet | n/a | |
| 07-07 | no bug yet | n/a | |
| 07-08 | no bug yet | n/a | |
| 07-09 | no bug yet | n/a | |
| 07-10 | no bug yet | n/a | |
| 07-11 | no bug yet | n/a | |
| 07-12 | no bug yet | n/a | |
| 07-13 | no bug yet | n/a | |
| 07-15 | no SECURITY.md | gap | add SECURITY.md (report privately, supported version: latest) |
| 07-16 | public repo; private vulnerability reporting `enabled: false` (gh api) | gap | turn it on (overlay section 8: "At go-public") |
| 07-17 | no report yet | n/a | |
| 07-18 | no report yet | n/a | |
| 07-19 | no known exposure; secret scanning on | n/a | |
| 07-20 | no dependency alerts | n/a | |
| 07-21 | no performance target | n/a | |
| 07-22 | no performance target | n/a | |

## Gap list (security first)

**Security, in this repo**
1. 03-03, 04-30, T02: validate `--ip`.
2. 03-06: `remove` should roll back on a failed apply.
3. 02-11, 03-71, 04-01: no tests for T01 to T03, or for anything else.
4. 07-15, 07-04, 07-16: no SECURITY.md, and private vulnerability reporting is off on a public repo.
5. 05-12: Dependabot alerts and security updates are off.
6. 05-16, 05-11, 05-18: the checkout action is not SHA-pinned, and there is no dependabot.yml.
7. 03-10: no ASVS V11/V13 item list.
8. 06-14: record a waiver for keys in config files. 06-17: add a rotation note.

**Security, user-level (all repos; from the overlay, not re-checked today)**
9. 01-14, 03-81: the blocking push hook.
10. 03-78: deny rules for `~/.ssh`, `~/.oci` and token stores.
11. 03-79: WSL2 sandbox.
12. 03-84: managed settings and a ConfigChange hook.
13. 03-87: a per-project MCP allowlist without send-capable connectors.

**Process**
14. 01-23, 00-14: confirm AC-01 to AC-08.
15. 02-16: approve the threat model and the README design.
16. 03-85, 04-09: approve the stop checks.
17. 00-17: commit the setup files and this review.
18. 01-17: add an outcome and success measure.
19. 03-70: shfmt.
20. 04-10: coverage once tests exist.
21. 05-01, 05-02, 05-04, 05-36: tag, Conventional Commits, CHANGELOG.
22. 05-24: CODEOWNERS. 05-25: `concurrency`.
23. 07-01, 07-02: issue template and labels.
24. 06-43: backups.

**Not checked (Steven to confirm)**
- 03-11, 06-34: server versions.
- 05-19: the repository's default token setting.
- 06-19 to 06-22: account 2FA, token type, yearly review, development machine hardening.

Each gap becomes a plan item or a waiver (00-01).
