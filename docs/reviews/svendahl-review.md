# svendahl review: project scan

- **Date:** 2026-12-31
- **Head:** bb6d18c, branch `chore/initialize-svendahl`
- **svendahl:** framework 0.2.3 (9ae057e); the project's generated files are at 0.2.2
- **Profile:** lite. **Triggers:** secrets, personal-data. **Stacks:** bash, github-actions. No overlay.
- **Baseline:** approved 2026-12-31 (01-requirements/SPEC.md)
- **Judgment:** svendahl:analyst job `scan`. The session spot-checked wgpeer lines 48-158 and the
  pull request and activity history; the rest is as the analyst reported it.

The defects below are fixed on branch `fix/modernize-lite` (2026-12-31). **Publish this file only
together with the fixes (07-04): the repository is public.**

## Local checks

| Check | Result |
|---|---|
| `shellcheck -x --severity=warning wgpeer` (0.11.0) | exit 0 |
| ShellCheck at all severities | 1 note: SC2012, wgpeer:103 |
| `bash -n wgpeer` | exit 0 |
| `shfmt -d -i 2 wgpeer` (3.15.0) | differs (145 diff lines) |
| Project tests | none exist |
| `emit-instructions.py --check` | exit 1, drift in 6 of 7 files |
| Not available | actionlint, gitleaks, kcov; bats is only in WSL |

Reproductions ran in WSL in a throwaway folder with stubbed `wg` and `wg-quick` and a fake root. No
real WireGuard was touched; results that depend on the real tools are marked *unverified*.

## History

Pull requests 1 to 4 are on `main`. The host also has pull request 5 (closed) and 6 to 9 (merged);
`main` was force-pushed from 0df5b8f back to cc71927 and tag `v1.0.0` was deleted on 2026-12-31 at
17:57 UTC. Pull request 7 (head 63763a0) is still readable and fixes about half the defects below.

## Defects

| # | AC / threat | wgpeer line | What happens | Fixed in PR 7? |
|---|---|---|---|---|
| D1 | AC-01, AC-09, AC-11, T02 | 50 | A failed `wg-quick strip` is lost and `wg syncconf` gets empty input; `add` and `remove` report success with 0 live peers. Real `wg` behaviour on empty input is *unverified*. | yes |
| D2 | AC-09, T02 | 103 | Rollback restores the newest `.bak-*` by modification time, not this run's backup. | yes |
| D3 | AC-11, T03 | 145-146 | When the apply fails in `remove`, the file has lost the peer but it is still live; a second `remove` says "no peer named". | yes |
| D4 | AC-11, T03, T05 | 133-144 | With `# peer: alice` inside her `[Peer]` block, `remove alice` also deletes the next peer; if her block is last, nothing is removed but it prints `Removed`. | no |
| D5 | AC-03, AC-11, T03 | 87, 89, 129 | Names are matched as patterns: `remove a.b` with only `axb` present prints `Removed 'a.b'`. | yes |
| D6 | AC-03, AC-11, T05 | 87, 129 | Names starting with `-` are read as grep options: `add -x` works twice and `-x` can't be removed. | no |
| D7 | AC-03, AC-11 | 87, 89, 94, 129 | `grep -q` with `pipefail` misses early matches in long lists; duplicates are accepted and existing peers reported missing. | yes |
| D8 | AC-01 | 105 | If `wg show` fails after the apply, the peer is live but no client config is written, no message is shown and the private key is lost. | no |
| D9 | AC-01 | 50, 16 | With `WG_DIR` changed, one file is edited and `/etc/wireguard/WG_IF.conf` applied (*inferred*). | yes |
| D10 | AC-07, T01 | 107, 120 | An existing `clients/` (755) or `NAME.conf` (644) keeps its mode, so a new private key is readable by others. | no |
| D11 | T01 | 144-145 | `wg0.conf.new`, holding the server key, is mode 644 until the `chmod`. | yes |
| D12 | AC-08 | 51 | Two changes in the same second share a backup name; the first is overwritten. | no |
| D13 | AC-12 | 60-61, 152 | A peer with two `AllowedIPs` lines is listed twice, one with none is left out, and a failed `wg show` shows `never`. | no |
| D14 | AC-02, AC-03 | 59-61 | `AllowedIPs` before `PublicKey` hides the address and key, so both can be reused (FUNCTIONAL.md records this as a limit). | no |
| D15 | AC-05 | 82, 92 | `--pubkey ""` generates and stores a private key instead of refusing. | no |
| D16 | T05 | 83, 88-89 | `--ip` accepts the server's own address and addresses outside the /24. | yes |
| D17 | FUNCTIONAL.md:35 | 82-83 | `--pubkey` or `--ip` as the last word exits 1 with no message. | no |
| D18 | T04 | 14 | A settings file with mode 666 is run as root, even for `help`. | yes |

No failing case was found for AC-04, AC-06, AC-10, AC-13, AC-14, AC-15 or AC-16.

## Phase 00

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 00-01 | no `docs/WAIVERS.md` | gap | G14 |
| 00-02 | no waivers yet | n/a | |
| 00-03 | first check of this baseline | n/a | |
| 00-06 | this review | met | |
| 00-14 | SPEC Source cells say `inferred` | gap | G13 |
| 00-15 | no test names an AC | gap | G6 |
| 00-16 | changelog and waivers missing | gap | G12, G14 |
| 00-17 | all project files in git | met | |
| 00-18 | fixes planned as one batch | met | |
| 00-20 | see 03-77 | gap | G17 |
| 00-21 | AGENTS.md, `.claude/` | met | |
| 00-25 | SPEC.md:8-21; settings.json:4 | met | see Profile record |
| 00-26 | no loosening found | met | |
| 00-27 | SPEC.md:21 | met | |

## Phase 01

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 01-01 | plan gate active | met | |
| 01-02 | no external APIs (SPEC.md:62) | n/a | |
| 01-03 | sources-checked hook, fails closed | met | |
| 01-04 | no earlier decision changed | n/a | |
| 01-05 | settings.json:7 `plan` | met | |
| 01-06 | no plan since the baseline | n/a | |
| 01-07 | same hook as 01-03 | met | |
| 01-08 | not a new build | n/a | |
| 01-10 | SPEC.md:55-60 | met | |
| 01-12 | no model or API use | n/a | |
| 01-14 | ask rules on `git push`; no blocking hook | gap | G16 |
| 01-15 | applies at the next plan | n/a | |
| 01-16 | 6 files drifted | gap | G11 |
| 01-17 | no success measure (SPEC.md:23-26) | gap | G13 |
| 01-21 | `inferred` although confirmed | gap | G13 |
| 01-22 | applies at the next plan | n/a | |
| 01-23 | SPEC.md:29-30, 86 | met | |
| 01-25 | no performance target | n/a | |
| 01-26 | SPEC.md:62 | met | |

## Phase 02

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 02-01 | SPEC, FUNCTIONAL, THREAT-MODEL exist | met | |
| 02-02 | FUNCTIONAL.md:35, README.md:23 don't hold (D1, D17) | gap | G1, G3 |
| 02-04 | no tests | gap | G6 |
| 02-05 | M1 to M5 | met | |
| 02-08 | SPEC.md:71-79 | met | |
| 02-09 | no ADRs | n/a | |
| 02-11 | THREAT-MODEL.md:88 | gap | G6 |
| 02-12 | written with the baseline | met | update with G1 to G5 |
| 02-16 | SPEC.md:86 | met | |
| 02-19 | no data store | n/a | |

## Phase 03

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 03-01 | conflicts reported here | met | |
| 03-02 | clear functions, no dead code | met | |
| 03-03 | D15, D16, D18 | gap | G3, G5 |
| 03-04 | D10, D11 | gap | G4 |
| 03-05 | no key in git history (pattern search); secret scanning and push protection on | met | |
| 03-06 | D1, D2, D3, D8, D17 | gap | G1, G3 |
| 03-07 | CI tools unpinned | gap | G7 |
| 03-08 | no tests | gap | G6 |
| 03-10 | open ASVS items (THREAT-MODEL.md:70, 78, 79) | gap | G4, G15 |
| 03-11 | checkout@v4 targets deprecated Node 20 | gap | G7 |
| 03-67 | wgpeer:1, 4 | met | |
| 03-68 | ShellCheck clean | met | |
| 03-69 | ci.yml:20-21 | met | |
| 03-70 | shfmt differs; not in CI | gap | G8 |
| 03-71 | no bats tests | gap | G6 |
| 03-72 | 172 lines; PR 7 reached 303 | met today | G14 |
| 03-77 | PR 4 records no review or OK | gap | G17 |
| 03-78 | deny rules miss `~/.ssh` and cloud folders | gap | G16 |
| 03-79 | no sandbox setting | gap | G16 |
| 03-80 | runs as the normal user | met | |
| 03-81 | ask rules only | gap | G16 |
| 03-83 | no ask rule for installs | gap | G16 |
| 03-84 | no managed settings | gap | G16 |
| 03-85 | syntax and lint only | gap | G8, G6 |
| 03-86 | no automatic check | gap | G16 |
| 03-87 | mail and drive connectors attached | gap | G16 |
| 03-88 | audit approval hook | met | |
| 03-89 | sources-checked hook | met | |
| 03-91 | settings.json:7 | met | |
| 03-107, 03-108 | no performance change | n/a | |
| 03-110 | at most 253 peers | met | |
| 03-111 | no network calls | n/a | |

## Phase 04

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 04-01 to 04-05 | only `.gitkeep` in the test folder | gap | G6 |
| 04-06, 04-07 | no tests | n/a | |
| 04-08 | commands and results shown | met | |
| 04-09 | CI is lint only | gap | G6 |
| 04-10 | coverage not measured | gap | G14 |
| 04-13 | no exclusions | n/a | |
| 04-30 | D15, D16; no tests | gap | G3, G6 |

## Phase 05

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 05-01 | no tag | gap | G12 |
| 05-02 | commits comply | met | |
| 05-03 | Lite: tag by hand | n/a | |
| 05-04 | no CHANGELOG.md | gap | G12 |
| 05-05 | no release now; last `main` run green | n/a | |
| 05-07, 05-13 | no package ecosystem | n/a | |
| 05-08 | no new dependency yet | n/a | |
| 05-09 | CI takes what apt offers | gap | G7 |
| 05-10 | all used | met | |
| 05-11, 05-18 | no `dependabot.yml` | gap | G7 |
| 05-12 | alerts and security updates off | gap | G9 |
| 05-14 | nothing deployed | n/a | |
| 05-15 | tools maintained (*unverified*) | met | |
| 05-16 | `checkout@v4` | gap | G7 |
| 05-17 | ShellCheck unpinned | gap | G7 |
| 05-19 to 05-23 | read-only token, no expressions, no secrets, no self-hosted runners | met | |
| 05-24 | no CODEOWNERS | gap | G7 |
| 05-25 | no `concurrency` | gap | G7 |
| 05-36 | no tag or changelog | gap | G12 |

## Phase 06

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 06-14 | keys in plain files | gap | G15 |
| 06-15 | keys pass by stdin or file | met | |
| 06-16 | D10, D11 | gap | G4 |
| 06-17 | no rotation steps in the README | gap | G10 |
| 06-19 | 2FA type not visible (*unverified*) | gap | G16 |
| 06-20 | broad `repo` and `workflow` token scopes | gap | G16 |
| 06-21 | no review log | gap | G16 |
| 06-22 | disk encryption, lock, updates not checked (*unverified*) | gap | G16 |
| 06-25 | no keys in output | met | test in G6 |
| 06-34 | see 03-11 | gap | G7 |
| 06-37 | no framework | n/a | |
| 06-38 | nothing known outstanding; alerts off | n/a | G9 |
| 06-43 | no backup job; bb6d18c exists only locally | gap | G16 |

## Phase 07

| ID | Evidence | Status | Fix |
|---|---|---|---|
| 07-01, 07-02 | defects have no issues or severity labels | gap | G17 |
| 07-04 | no public issues; must not push unfixed | gap | G17 |
| 07-05, 07-07, 07-08, 07-11, 07-12 | apply to the D1 to D18 fixes | next PR | G1 to G6 |
| 07-09 | no AC for `--ip` range, settings-file safety, `remove` rollback | gap | G13 |
| 07-10 | `main` unprotected | gap | G9 |
| 07-13 | no changelog | gap | G12 |
| 07-15 to 07-18, 07-20 | no SECURITY.md; private reporting and alerts off | gap | G9 |
| 07-19 | THREAT-MODEL.md:62-63; no exposed key found | met | |
| 07-21, 07-22 | no performance target | n/a | |

## Gaps, security first

S is under about 30 changed lines, M is 30 to 150, L is more.

| # | Rules | Missing | Fix | Size | Recommendation | Decision |
|---|---|---|---|---|---|---|
| G1 | 03-06, 02-02 | Failed changes not caught or undone (D1-D3, D8, D9) | Strip first and stop on failure; roll back from this run's backup | M | fix | fix |
| G2 | AC-02/03/08/11/12 | Peers misread or mismatched (D4-D7, D12-D14) | One block-aware parser, exact matching, unique backup names | M | fix | fix |
| G3 | 03-03, 04-30 | Input not checked (D15-D17) | Check `--ip`; refuse empty or missing values | S | fix | fix |
| G4 | 03-04, 06-16 | Key files readable by others (D10, D11) | `umask 077`; set modes on existing files | S | fix | fix |
| G5 | 03-03 | Settings file run as root unchecked (D18) | Check owner and mode before loading | M | fix | fix |
| G6 | 02-04, 02-11, 03-71, 04-01..05, 04-09 | No tests | Bats suite for AC-01..16, T01..T06, D1..D18; run in CI | L | fix | fix |
| G7 | 05-09/11/16-18/24/25, 03-07, 03-11 | CI unpinned and outdated | Pin by SHA; Dependabot; CODEOWNERS | M | fix | fix |
| G8 | 03-70, 03-85 | Not formatted | `shfmt -i 2` in its own commit and in CI | S | fix | fix |
| G9 | 05-12, 07-10, 07-15..18, 07-20 | No SECURITY.md; GitHub protections off | Add the file; owner changes the GitHub settings | S | fix | fix |
| G10 | 06-17 | No key-leak or lost-device steps in README | Add a key lifecycle section | S | fix | fix |
| G11 | 01-16 | Generated files at 0.2.2; vendored checker lacks a 0.2.3 security fix | Re-run `emit-instructions.py` | S | fix | fix |
| G12 | 05-01/04/36, 07-13 | No changelog or tag | CHANGELOG.md; tag after merge | S | fix | fix |
| G13 | 00-14, 01-17, 01-21, 07-09 | AC sources, success measure, three missing ACs | Update SPEC; propose the ACs | S | fix | fix |
| G14 | 00-01, 03-72, 04-10 | No waiver file; script will pass 200 lines; no coverage | Create `docs/WAIVERS.md` | S | fix the file; waive 03-72 and 04-10 | fix the file; 03-72, 04-10 waived |
| G15 | 06-14, 03-10 | Keys in plain files | None practical: `wg-quick` reads its key from a file | S | waive | waived |
| G16 | 01-14, 03-78..87, 06-19..22, 06-43 | Workstation and account guardrails, outside this repo | Separate workspace session | M | waive here, short expiry | waived here |
| G17 | 03-77, 00-20, 07-01/02/04 | Defects not recorded; PR 4 has no review record | Labels, bug template; security defects stay private | S | fix | fix |

## Profile record

Lite still matches what was approved; no new trigger. Checklist question 3 ("could a failure lose or
expose other people's data") is answered "no" with no written reason, while D10 and D11 can expose
other people's keys. A strict "yes" means Standard.

## Decisions (Steven Lindahl, 2026-12-31)

- Fix or waive: as recommended (table above; waivers in docs/WAIVERS.md).
- The batch is built fresh; pull request 7 is not used.
- Profile stays lite; the reason for checklist question 3 is added to the SPEC in the batch.

## Open questions for the plan

- Refuse names starting with `-` (narrows AC-15)?
- Hand-written peers (D4, D14): support them, or refuse to change a config wgpeer can't read safely?
- New ACs for the `--ip` range, the settings-file check and `remove` rollback.
- Next tag: higher than the deleted `v1.0.0`?
- 2FA type on the GitHub account; disk encryption on this PC.

## Review of the fixes (03-77)

2026-12-31, fresh context, cc71927..4bdf397: conformance, security and silent-failure reviewers, then
triage: 23 findings merged into 17, none refuted (1 high, 4 medium, 12 low). D19 (`add` accepted the
server's own key) was found while planning.

Decision (Steven Lindahl, 2026-12-31): correct 1 to 16; leave 17 (generated files one framework
version behind) to the next `/svendahl review`.

| # | Severity | Finding | Outcome |
|---|---|---|---|
| 1 | high | a key listed twice: `remove` reported success while the device kept access | fixed |
| 2 | medium | hangup or Ctrl-C mid-change split file and live peers | fixed |
| 3 | medium | nine safety checks untested | fixed |
| 4 | medium | threat model out of date | fixed |
| 5 | medium | a failing settings file ended the run without a word | fixed |
| 6-14 | low | extra arguments, here-string, silent abort, mistyped settings path, lost-key message, symlink, qr message, partial backup, design table | fixed |
| 15 | low | a second server address could be given to a client | fixed |
| 16 | low | `wg` errors could print a key | fixed |
| 17 | low | generated files at framework 0.2.3 | left |
