# wgpeer: svendahl "Existing project" stage 5 (one batch)

Profile: standard (raised from lite at J-1, 00-25: family devices depend on the wg0 config wgpeer edits; impact checklist Q2 "yes")
Triggers: secrets

## Context

Stage 5 of svendahl setup on wgpeer (setup.md "Existing project" step 5). Stage 3
(`docs/svendahl-review.md`) found 22 gap groups; Sven chose **fix** for every one. This plan puts
all of them on **one local branch, one PR, a commit per gap group** (00-18), followed by one
`/svendahl review change` round and its corrections. The setup files written on 2026-12-23
(uncommitted) join the same batch. No new project scan. Nothing is pushed or opened on GitHub
without Sven's "push it" (01-14); local commits on the branch only with his OK.

## Decisions (2026-12-23)

- **J-1:** profile lite -> **standard** (Sven, 12:00). Recorded in SPEC.md (00-25).
- **J-2:** keep **bash** with a 03-72 waiver (Sven, 12:00).
- **Standard scope:** only what a Standard merge needs (Sven, ~12:09): SPEC.md, the plan in
  `docs/plans/` (01-28), `Implements:`/`Design:` lines (03-73), the conformance review (03-74 to
  03-76), changed-line coverage (04-10). The other Standard-only rules go to a dated gap list for
  a second PR (no scan; listed from `applicable-rules.py` output).
- **Step 31 answers (Sven, 2026-12-23), all as recommended:**
  - D1: build traceability now (commit 15, 03-105).
  - D2: AC-12 becomes "If applying fails during add or remove, then wgpeer shall restore the
    server config from the backup it just made, re-apply it, remove any client config it wrote,
    and exit with an error." New approval line and change-log row (07-09).
  - D3: new AC-18 "When add or remove saves a backup, wgpeer shall keep only the newest
    KEEP_BACKUPS backups (default 10) and delete the older ones."
  - D4: new AC-19 "When run with --version, wgpeer shall print its version and exit 0."
  - D5: AC-01..AC-17 must, AC-18 and AC-19 should; all Release v1.0.0 (first tag).
  - D6: cost "a few peers a year; a bad hand edit has taken the VPN down until it was fixed from
    the console"; outcome "adding a peer is one command with no hand edits"; measure "no VPN
    outage caused by a peer change in the 6 months after v1.0.0".
  - G-11: after commit 3, stop and confirm AC-01..AC-19 one by one (4 per question); record in
    SPEC.md's approval record.
  - Q1 SHA pins now (lockfile follow-up); Q2+Q4 gitleaks MIT binary and pinned upstream shfmt,
    bats-core, bats-support, bats-assert with checksums; Q3 kcov + diff-cover gate (diff-cover
    approved as a new CI dependency, 03-83), fallback to measured + waiver if kcov is flaky;
    Q5 03-79 waiver (no sandbox on native Windows); Q6 hand CHANGELOG now, release-please (05-03)
    follow-up; Q7 Sven turns on secret scanning, push protection, private vulnerability reporting.

## Approach: branch and commits

Branch `svendahl/stage5-batch` from `main` (cc71927). Each commit message ends with `Refs:`
(03-73) and the Co-Authored-By line. Test first where it fits (implement.md step 2).

| # | Gap(s) | What changes | Files | Test or check |
|---|---|---|---|---|
| 1 | G-20 + setup | Commit the setup files; `WAIVERS.md` with 03-72 (J-2), 06-14 (G-16), 03-79 (G-13, if Q5 = waiver), each with compensating controls, approver, expiry | AGENTS.md, CLAUDE.md, .claude/settings.json, .claude/rules/, .claude/claude-security-guidance.md, tools/svendahl/, THREAT-MODEL.md, README.md, docs/svendahl-review.md, WAIVERS.md | `emit-instructions.py --check` drift 0; `git diff --cached --stat` |
| 2 | G-09, G-19 | `.gitattributes` `* text=auto eol=lf`; `git add --renormalize .`; `.gitignore` with `.claude/settings.local.json` | .gitattributes, .gitignore | `git ls-files --eol` all `w/lf`; `shellcheck -x --severity=warning wgpeer` exit 0 on disk; `git check-ignore .claude/settings.local.json` |
| 3 | J-1, G-10, G-11, D5 | `SPEC.md` from templates/SPEC.md: profile record (standard, Q2 yes), Problem with cost (D6), Outcome and measure, Stakeholders (operator, family device users, WireGuard), Quality requirements (only those that apply, rest removed with a reason), AC-01..AC-17 with Priority/Release/Source/Test, approval record, change log. README keeps usage and points to SPEC.md | SPEC.md, README.md | Sven confirms each AC (01-23); `[NEEDS CLARIFICATION]` count 0 |
| 4 | G-08 | `.editorconfig` (house style), `shfmt -w` once, reason on the SC1090 disable | .editorconfig, wgpeer | `shfmt -d .` empty; shellcheck exit 0 |
| 5 | G-07, 03-86 | bats-core tests for AC-01..AC-17 and T01..T03 (names carry the IDs, 02-04, 02-11) with stub `wg`/`wg-quick`/`qrencode` on PATH and `WG_DIR` in `$BATS_TEST_TMPDIR` via a root-owned test config; a test-weakening check script (assert/test counts vs main, skip markers) | test/*.bats, test/stubs/, test/helpers.bash, tools/check-test-weakening.sh | `bats test/` green in CI; AC-01 runs as non-root, the rest under `sudo` (CI runner) |
| 6 | G-07 CI, Q3 | CI jobs: shellcheck, `shfmt -d .`, bats, kcov around each `wgpeer` call merged to Cobertura, `diff-cover --fail-under=90` (04-10); test-weakening check | .github/workflows/ci.yml | CI green; coverage report attached as artifact |
| 7 | G-02 | Validate `--ip` (in the server /24, .2-.254, not taken) and every sourced setting against an allowlist (`WG_IF` `^[A-Za-z0-9_=+.-]{1,15}$`, absolute paths, DNS/MTU/ENDPOINT shapes); refuse a `WGPEER_CONF` not owned by root or writable by group/other; replace `bash -c` in `apply()` with a direct `wg syncconf "$WG_IF" <(wg-quick strip "$WG_IF")` | wgpeer, SPEC.md (AC-17 wording if needed, Sven's OK) | failing bats tests first (T02, T03, 04-30 malformed/oversized input) |
| 8 | G-03 | `umask 077` at the top of the script | wgpeer | bats: `wg0.conf.new`, backups and client configs are 600 (T01) |
| 9 | G-04, D2 | SPEC AC-12 changed first with a new approval line (07-09); then rollback for `remove` and for any failure after `apply` in `add` (restore backup, re-apply, remove the client config) | SPEC.md, wgpeer | bats: stub `wg syncconf` fails -> config byte-identical to before, exit non-zero |
| 10 | G-12, D3 | Keep the newest `KEEP_BACKUPS` (default 10) backups; AC-18 (if D3 yes) | wgpeer, SPEC.md, wgpeer.conf.example | bats: 12 backups -> 10 left, newest kept |
| 11 | G-06, Q2 | gitleaks binary pinned by version + checksum in CI (job with no secrets, `contents: read`) and `.pre-commit-config.yaml` | .github/workflows/ci.yml, .pre-commit-config.yaml, .gitleaks.toml (only if needed) | CI job green on full history |
| 12 | G-15, Q1, 01-28 | Pin every action by full SHA with version comment (checkout v7.0.1 `3d3c42e…`), `permissions: contents: read`, `timeout-minutes`, `concurrency`; `dependabot.yml` (github-actions, weekly, grouped); `.github/CODEOWNERS` (owns itself, workflows, dependabot.yml); `svendahl-plans.yml` from templates/ci; this plan saved as `docs/plans/2026-12-23-stage5-batch.md` | .github/workflows/*.yml, .github/dependabot.yml, .github/CODEOWNERS, docs/plans/ | `actionlint` if available, else review; CI green |
| 13 | G-14, G-18, D4, Q6 | `CHANGELOG.md` (Keep a Changelog 1.1.0), `--version` (AC-19 if D4 yes), SemVer 2.0.0; `SECURITY.md` pointing to private vulnerability reporting; `.github/ISSUE_TEMPLATE/bug.md` | CHANGELOG.md, wgpeer, SECURITY.md, .github/ISSUE_TEMPLATE/bug.md | bats for `--version` |
| 14 | G-16, G-12 note | SPEC/README: key rotation and key-exposure steps; THREAT-MODEL.md updated for the new controls (T01-T03 tests linked) | SPEC.md or README.md, THREAT-MODEL.md | review |
| 15 | D1 (if now) | `tools/traceability.sh`: AC/T IDs in SPEC.md and THREAT-MODEL.md vs test names -> `docs/traceability.md`; CI fails on a must-AC or threat with no test | tools/traceability.sh, docs/traceability.md, ci.yml | bats for the script; CI |
| 16 | 03-85, G-09 | `.claude/svendahl.json` Stop checks: `shellcheck -x --severity=warning wgpeer`, `shfmt -d .`, `bash -n wgpeer` (bats runs in CI; houndy is Windows) | .claude/svendahl.json | Sven runs `node "C:\svendahl\claude\svendahl\hooks\approve.js" "<project>"` himself |
| 17 | deferred list | Addendum to docs/svendahl-review.md: the Standard-only rules not covered here, dated, for a second PR, plus the follow-ups (actions lockfile, release-please 05-03) | docs/svendahl-review.md | none |

The script will pass ~200 lines: covered by the 03-72 waiver (J-2).

**For Sven (outside the repo; exact steps given at the end, not done by me):**
- `.claude/settings.json` floor `SVENDAHL_PROFILE` lite -> standard (the file is Edit-denied to the agent, 03-84).
- G-01 user-settings deny rules (`Read`/`Edit` on `~/.ssh/**`, cloud credential folders, `**/*.key`, `/etc/wireguard/**`).
- G-01b `deniedMcpServers` with the claude.ai connector display names (Gmail, Drive, Calendar, M365, Spotify, ...) for coding sessions, or a per-project allowlist.
- G-05 ask rules on install commands; a PreToolUse hook that blocks `git push` (exit 2).
- G-13 sandbox: not available on native Windows -> waiver (or WSL2).
- Q7 repo settings: secret scanning, push protection, private vulnerability reporting.
- G-17 a scheduled `git bundle` of the repo to OneDrive.
- G-F1 is a framework follow-up (fix `C:\svendahl\claude\svendahl\tools\check-citations.py`, then re-run emit-instructions). The vendored copy is not edited.
- Framework gap: `stacks/bash.md` names no coverage tool (04 §7).
- Installs need Sven's OK first (03-83): bats-core, bats-support, bats-assert, shfmt, gitleaks, kcov, diff-cover (in CI; locally only what the Stop checks need: shfmt).

## Verification

1. Local, after each commit: `shellcheck -x --severity=warning wgpeer`, `shfmt -d .`, `bash -n wgpeer`,
   `python -I tools/svendahl/../emit-instructions.py --check` equivalent (drift 0), `git ls-files --eol`.
2. bats: no local bats on Windows; CI runs them. If WSL2 is present on houndy (unverified), also
   run `bats test/` there.
3. CI is not run until Sven's "push it": report states CI as not yet run.
4. `/svendahl review change`: svendahl:conformance-reviewer (03-74, 03-75) and
   svendahl:security-reviewer (secrets trigger), fresh context, base cc71927..branch head; apply
   the corrections; stop. Sven's OK names the review (03-77).

## Definition of Ready (00-14)

1 Problem/outcome: in SPEC.md after D6 (commit 3, before any code commit). 2 ACs: all 17 confirmed
by Steven Lindahl 2026-12-23; Priority/Release set at D5; none inferred. 3 No open
`[NEEDS CLARIFICATION]` on a must-AC after D6. 4 Profile/triggers stated; design update: none
needed beyond SPEC (no DESIGN.md at this scope; deferred). 5 Sources checked: below. DoR met once
D1-D6 are answered (done 2026-12-23) and AC-01..AC-19 are confirmed one by one after commit 3,
before commit 5 (the first code commit). **DoR met** for commits 1-4; for code commits once the
AC-by-AC confirmation is recorded.

## Sources checked
Layers: AI/tool (Claude Code settings, permissions, hooks, sandbox, MCP keys), platform (GitHub Actions ubuntu-latest, GitHub repo features for a public repo on Free), dependencies (actions/checkout, bats-core, bats-support, bats-assert, ShellCheck, shfmt, kcov, diff-cover, gitleaks, WireGuard wg), standards (Keep a Changelog, SemVer, gitattributes)

- https://github.com/actions/checkout/releases read 2026-12-23: latest v7.0.1; pin commit 3d3c42e5aac5ba805825da76410c181273ba90b1 (agent: git ls-remote); ci.yml `@v4` (node20) replaced.
- https://github.blog/changelog/2026-09-24-node-20-is-no-longer-available-in-github-actions/ read 2026-12-23: Node 20 actions must go.
- https://docs.github.com/en/actions/reference/security/secure-use read 2026-12-23: SHA pins from the action's own repo; lockfile preferred where adopted (Q1).
- https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles read 2026-12-23: lockfile needs a gh extension (new tool, follow-up).
- https://docs.github.com/en/code-security/getting-started/github-security-features read 2026-12-23: public repo gets secret scanning and push protection (Q7).
- https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/configuring-private-vulnerability-reporting-for-a-repository read 2026-12-23: SECURITY.md points to private reporting.
- https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets read 2026-12-23: rulesets on public Free repos unverified; CODEOWNERS stays advisory.
- https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference read 2026-12-23: default 3-day cooldown; no cooldown key.
- https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners read 2026-12-23: CODEOWNERS owns itself.
- https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency read 2026-12-23: concurrency group pattern.
- https://github.com/actions/runner-images read 2026-12-23: ubuntu-latest is the newest stable image (26.04).
- https://github.com/SimonKagstrom/kcov read 2026-12-23: kcov covers bash, Cobertura output; diff-cover for changed lines (Q3).
- https://github.com/gitleaks/gitleaks read 2026-12-23: security patches only; MIT binary used directly (Q2).
- https://github.com/gitleaks/gitleaks-action read 2026-12-23: EULA product; not used.
- https://bats-core.readthedocs.io/en/stable/writing-tests.html read 2026-12-23: per-test temp dir for WG_DIR.
- https://github.com/mvdan/sh/blob/master/cmd/shfmt/shfmt.1.scd read 2026-12-23: shfmt reads .editorconfig; CI uses `shfmt -d .`.
- https://code.claude.com/docs/en/sandboxing.md read 2026-12-23: no Bash sandbox on native Windows (G-13, Q5).
- https://code.claude.com/docs/en/settings-reference.md read 2026-12-23: sandbox and MCP keys for Sven's steps (G-01b, G-13).
- https://code.claude.com/docs/en/permissions.md read 2026-12-23: deny rules don't cover subprocesses (G-01 limits stated).
- https://code.claude.com/docs/en/hooks.md read 2026-12-23: exit 2 blocks a tool call (G-05 push hook).
- https://keepachangelog.com/en/1.1.0/ read 2026-12-23: CHANGELOG format.
- https://semver.org/ read 2026-12-23: version scheme.
- https://git-scm.com/docs/gitattributes read 2026-12-23: eol=lf and renormalize (G-09).
- https://git.zx2c4.com/wireguard-tools/about/src/man/wg.8 read 2026-12-23: syncconf semantics behind the rollback design (G-04).
- (from memory, not re-checked): bats-assert loading syntax; ShellCheck's own site; Fedora's wireguard-tools version.
- (agent-reported, not quote-checked): checkout v4 declares node20 and v7.0.1 node24 (quotes under 20 characters, rejected by the checker); Keep a Changelog version 1.1.0 (same); `wg syncconf` semantics (git.zx2c4.com returned HTTP 502 on 2026-12-23). None of these supports a decision alone: the Node 20 retirement line and the release page carry the checkout decision.
- https://github.blog/changelog/2026-09-24-node-20-is-no-longer-available-in-github-actions/ | Node 20 is no longer available on GitHub Actions runners.
- https://docs.github.com/en/actions/reference/security/secure-use | supersedes SHA pinning for repositories that adopt it
- https://docs.github.com/en/actions/reference/security/secure-use | you should verify it is from the action's repository and not a repository fork
- https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles | a GitHub CLI extension, and should never be edited by hand.
- https://docs.github.com/en/code-security/getting-started/github-security-features | Push protection for users is on by default
- https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/configuring-private-vulnerability-reporting-for-a-repository | Owners and administrators of public repositories can allow security researchers to report vulnerabilities
- https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets | for customers on GitHub Team and GitHub Enterprise plans
- https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference | not considered for a version update until 3 days after its release
- https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners | you also need to define an owner for the CODEOWNERS file itself
- https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency | cancel-in-progress: true
- https://github.com/actions/runner-images | These labels point towards the newest stable OS version available.
- https://github.com/SimonKagstrom/kcov/issues/476 | Coverage not captured for Bash functions tested by Bats
- https://github.com/SimonKagstrom/kcov/issues/479 | Changing current directory results in no coverage
- https://github.com/gitleaks/gitleaks | Future releases will be security patches only.
- https://github.com/gitleaks/gitleaks-action | Only required for Organizations, not personal accounts.
- https://github.com/gitleaks/gitleaks-action/blob/v3.0.0/LICENSE.txt | GITLEAKS-ACTION END-USER LICENSE AGREEMENT
- https://bats-core.readthedocs.io/en/stable/writing-tests.html | is a temporary directory unique for each test.
- https://github.com/mvdan/sh/blob/master/cmd/shfmt/shfmt.1.scd | If any EditorConfig files are found, they will be used to apply formatting
- https://code.claude.com/docs/en/sandboxing.md | Bash sandboxing runs on macOS, Linux, and WSL2.
- https://code.claude.com/docs/en/sandbox-admin-config.md | On Windows, Bash sandboxing runs only in WSL2.
- https://code.claude.com/docs/en/settings-reference.md | entries also accept a claude.ai connector's display name
- https://code.claude.com/docs/en/permissions.md | Read and Edit deny rules apply to Claude's built-in file tools.
- https://code.claude.com/docs/en/hooks.md | Exit with code 2 to block the action.
- https://semver.org/ | Semantic Versioning 2.0.0
- https://git-scm.com/docs/gitattributes | git add --renormalize .
External APIs: none (wgpeer calls no external API at runtime; CI uses the gitleaks binary, so nothing goes to a licence server)
Citation check: pass (verifier, 2026-12-23)
