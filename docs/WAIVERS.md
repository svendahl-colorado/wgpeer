# wgpeer: waivers

> Time-bound exceptions to svendahl rules (rule 00-01). An expired waiver is a review failure.
> Renewing a waiver needs a new approval line, not an edited date.

| Rule ID | What is waived | Reason | Compensating control | Approved by | Approved on | Expires | Status |
|---|---|---|---|---|---|---|---|
| 03-72 | Rewriting `wgpeer` in Python once it passes about 200 lines | A rewrite during a security batch adds risk | Named tests for every criterion and threat; ShellCheck in CI | Steven Lindahl | 2026-12-31 | 2027-03-31 | active |
| 04-10 | Measuring line coverage | No coverage tool is set up for the script | A named test for every criterion and threat | Steven Lindahl | 2026-12-31 | 2027-03-31 | active |
| 06-14 | Keeping keys in a secrets store (also 03-10: ASVS 13.3.1, 11.1.1) | `wg-quick` reads its key from a file | Root-only files; `--pubkey` keeps client private keys off the server | Steven Lindahl | 2026-12-31 | 2027-12-31 | active |
| 01-14, 03-78, 03-79, 03-81, 03-83, 03-84, 03-86, 03-87, 06-19, 06-20, 06-21, 06-22, 06-43 | The workstation and account guardrails (gap G16 of the 2026-12-31 review) | No commit in this repository can provide them | Ask rules on `git push`; settings files the agent cannot edit; push only with the release approver's OK | Steven Lindahl | 2026-12-31 | 2027-01-31 | active |
