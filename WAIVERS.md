# wgpeer: waivers

> Time-bound exceptions to any svendahl rule (rule 00-01). Every waiver has an expiry; the project
> review reports an expired waiver as a failure. Renewing a waiver needs a new approval line, not an
> edited date.

| Rule ID | What is waived | Reason | Compensating control | Approved by | Approved on | Expires | Status |
|---|---|---|---|---|---|---|---|
| 03-72 | `wgpeer` stays a bash script past about 200 lines (285 after shfmt, which splits one-line commands) | The growth is input checks, rollback and formatting; the script has no data structures, and every target server already has bash and wireguard-tools | ShellCheck (warnings fail CI), a bats suite run as root in CI, and a fresh-context review of every PR | Steven Lindahl | 2026-12-17 | 2027-03-31 (next quarterly review) | active |

## Notes
- A vulnerability exception (05 section 2) is a waiver too: record it here with the advisory ID.
- A standards gap open for more than two quarterly checks needs a waiver.
- Close a waiver when the rule is met; keep the row for history.
