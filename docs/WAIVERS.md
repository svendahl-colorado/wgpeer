# wgpeer: waivers

> Time-bound exceptions to any svendahl rule (rule 00-01). Every waiver has an expiry; the project
> review reports an expired waiver as a failure. Renewing a waiver needs a new approval line, not an
> edited date. Gaps are from [reviews/svendahl-review.md](reviews/svendahl-review.md) (2026-12-23).

| Rule ID | What is waived | Reason | Compensating control | Approved by | Approved on | Expires | Status |
|---|---|---|---|---|---|---|---|
| 04-10 | coverage measurement at Lite (G10) | kcov is a heavy extra dependency for one 200-line script | every acceptance criterion and threat ID has a bats test that names it (02-04, 02-11) | Steven Lindahl | 2026-12-23 | 2027-06-30 | active |
| 03-78 | deny rules for `~/.ssh`, `~/.oci` and token stores (W1) | workspace setting, outside this repo | no keys on houndy for wgpeer; existing deny rules on `.env*`, `*.pem`, `*.key` | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-79 | agent sandbox (W2) | native Windows has no Claude Code sandbox; WSL2 plan not set up (overlay section 6) | plan mode by default; push ask rules; approver reviews every diff | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-81 | blocking hook for push forms the ask rules miss (W3) | workspace hook not built | ask rules on `git push` (Bash and PowerShell) | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-83 | ask rules before installs (W4) | workspace setting | the plan stop for new dependencies (05-08) | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-84 | managed settings and `blockWritesOutsideWorkingDirectories` (W5) | workspace setting | committed deny rules on the settings files | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-86 | automatic test-weakening check (W6) | needs per-language tooling | the review round reads test diffs | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-87 | no send-capable MCP servers in a coding session (W7) | connectors are account-wide in the desktop app | send actions need the approver's explicit OK in chat | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 06-19 | passkey 2FA confirmed on every account (W8) | not checked | GitHub 2FA (type unverified) | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 06-20 | fine-grained, expiring tokens (W9) | `gh` uses an OAuth token with `repo` scope | token stays on houndy; push needs the approver | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 06-21 | yearly review of keys and grants (W10) | first review not done | — | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 06-22 | development machine hardening confirmed (W11) | not checked | Windows updates (unverified) | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 06-43 | git backups outside the code host (W12) | houndy backup plan paused | a local clone on houndy | Steven Lindahl | 2026-12-23 | 2027-03-31 | active |
| 03-72 | a script past about 200 lines becomes Python (G19) | `wgpeer` is 303 lines after shfmt, the G1 to G4 fixes and the review round (172 before); Sven chose to keep bash | ShellCheck at warning level and shfmt in CI; a bats test for every acceptance criterion and threat | Steven Lindahl | 2026-12-23 | 2027-06-30 | active |

## Notes
- W1 to W12 are workspace or account gaps; they are fixed in a separate workspace session, not in
  this repo.
- G19 (03-72): Sven chose to keep bash on 2026-12-23; the script passed 200 lines in the modernize
  batch, so the row above records it. Revisit at expiry, or sooner if the script grows again.
