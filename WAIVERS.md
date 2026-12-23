# wgpeer: waivers

> Time-bound exceptions to any svendahl rule (rule 00-01). Every waiver has an expiry; the project
> review reports an expired waiver as a failure. Renewing a waiver needs a new approval line, not an
> edited date.

| Rule ID | What is waived | Reason | Compensating control | Approved by | Approved on | Expires | Status |
|---|---|---|---|---|---|---|---|
| 03-72 | "A script that grows past about 200 lines ... becomes Python": `wgpeer` stays bash past ~200 lines | wgpeer is a thin wrapper over `wg` and `wg-quick`; a Python port would still shell out to them, and the single-file install is part of the product. Decided at J-2 (stage 5) | bats-core tests for every AC and threat; ShellCheck with warnings failing CI; shfmt; changed-line coverage gate. Revisit when the script needs data structures beyond awk arrays or passes ~300 lines | Steven Lindahl | 2026-12-23 | 2027-06-23 | superseded 2026-12-23 (revisit trigger reached: 312 lines) |
| 03-72 | Same as above, renewed after its revisit | Revisited 2026-12-23 at 312 lines, after the change review (finding M3): the reasons hold, and the script now has tests and CI. Kept bash | Same controls as above, plus traceability (03-105) and the Stop checks (03-85). Revisit when the script needs data structures beyond awk arrays or passes ~450 lines | Steven Lindahl | 2026-12-23 | 2027-06-23 | active |
| 06-14 | Keys from a vault: the server private key, peer private keys and preshared keys live in files under `/etc/wireguard` | `wg-quick` reads keys only from its config files (`PrivateKey`, `PresharedKey`); it has no vault interface | Files owned by root, mode 600, written under `umask 077`; backups kept to the newest `KEEP_BACKUPS`; no key in git (gitleaks in pre-commit and CI); agent deny rules on `/etc/wireguard` and key files; rotation and exposure steps in README | Steven Lindahl | 2026-12-23 | 2027-06-23 | active |
| 03-79 | "Run the agent sandboxed where the platform allows": Claude Code on houndy (native Windows) runs without the Bash sandbox | Claude Code's Bash sandbox runs on macOS, Linux and WSL2 only, not on native Windows (code.claude.com/docs/en/sandboxing, read 2026-12-23) | Read/Edit deny rules on credential and key paths in user settings; a blocking hook on `git push`; ask rules on install commands; send-capable connectors denied in coding sessions; plan mode by default. Lifted by working on wgpeer from WSL2 with the sandbox on | Steven Lindahl | 2026-12-23 | 2027-06-23 | active |

## Notes

- The 03-79 compensating controls in user settings are Sven's to apply (stage 5 steps G-01, G-01b, G-05); until then this waiver's controls are partly planned, not in force.
- The 06-14 control "agent deny rules on `/etc/wireguard` and key files" is planned, not in force: it is Sven's step G-01 in user settings (found in the change review, L4).
- Close a waiver when the rule is met; keep the row for history.
