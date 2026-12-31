# wgpeer: specification (Lite)

> Lite profile (svendahl core/profiles.md). What the user sees is in
> [FUNCTIONAL.md](../02-designs/functional/FUNCTIONAL.md); the README is the user guide. Update this
> file in the same PR as the code that changes the behavior.

- **Status:** baseline of the existing code, approved 2026-12-31 (AC-01 to AC-16)
- **Profile record (00-25):** lite; impact low; approved by Steven Lindahl, 2026-12-31
- **Reason:** the peers are the operator's own devices plus family or friends, for whom an outage is
  a short inconvenience. Not client work. Source only: no published packages or release files.
- **Checklist answers:**
  - 1 yes: the operator, and a few people close to them for whom an outage is a short inconvenience.
  - 2 partly: family or friends have devices as peers, and their peer names and keys are in the
    files. Nobody's work depends on it. Read strictly, this is a yes (moderate, Standard); it is
    recorded as low on the product owner's description above; the approver accepted Lite on this
    reading (2026-12-31).
- **Question 3 (lose or expose other people's data), recorded as no:** the only data about others is
  the names and keys of a few family or friends' devices. The scan found that a defect could leave
  their keys readable (D10); that is fixed, not accepted, and the approver kept Lite (2026-12-31).
  - 3 to 8 no.
- **Triggers:** secrets (server and client private keys, preshared keys), personal-data (peer names,
  tunnel addresses and connection times of family or friends)
- **Stacks:** bash, github-actions
- **Roles (00-27):** product owner, approver and release approver: Steven Lindahl

## Problem
The operator of a `wg-quick` WireGuard server adds and removes devices by hand: make keys, pick a free
address, edit `wg0.conf`, reload, write a matching client config (README). A slip can cut off
other devices or leave a removed device with access. `wgpeer` does each job with one command.

**Success:** every criterion and threat has a passing test, and no `add` or `remove` leaves the server
file and the live peers different without saying so.

## Acceptance criteria
AC-01 to AC-16 were inferred from the code by svendahl:analyst, and the product
owner confirmed each on 2026-12-31 (01-21). AC-15 was changed and AC-17 to AC-20 added with the
modernize plan. Each test in the Test column is in `03-test-and-acceptance/tests/` (02-04).

| ID | Criterion (EARS) | Source | Test |
|---|---|---|---|
| AC-01 | When the operator runs `add NAME`, wgpeer shall add the peer to the server config, apply it without restarting the interface, and report the name, address and client config path. | Steven Lindahl (2026-12-31) | `test_ac01_add` |
| AC-02 | When `--ip` is not given, wgpeer shall assign the lowest free address from .2 to .254 in the server's /24; if the server address is not a /24 or none is free, it shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac02_next_address` |
| AC-03 | If the name, address or public key already belongs to a peer, then `add` shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac03_duplicates` |
| AC-04 | When `--pubkey` is not given, `add` shall generate a key pair and save a complete client config containing the private key. | Steven Lindahl (2026-12-31) | `test_ac04_generated_key` |
| AC-05 | When `--pubkey KEY` is given, `add` shall store no client private key and shall save a client config with a placeholder for it; if KEY is not a 44-character base64 key, it shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac05_own_key` |
| AC-06 | Where `--psk` is given, `add` shall generate a preshared key and write it to both the server and the client config. | Steven Lindahl (2026-12-31) | `test_ac06_psk` |
| AC-07 | When `add` creates the client directory or a client config, it shall make them accessible to root only (700 and 600). | Steven Lindahl (2026-12-31) | `test_ac07_modes` |
| AC-08 | Before `add` or `remove` changes the server config, wgpeer shall save a timestamped backup with the same permissions. | Steven Lindahl (2026-12-31) | `test_ac08_backup` |
| AC-09 | If applying a new peer fails, then `add` shall restore the server config as it was before the command and exit 1. | Steven Lindahl (2026-12-31) | `test_ac09_rollback` |
| AC-10 | When the operator runs `remove NAME` without `--yes`, wgpeer shall ask first, and shall change nothing unless the answer is `y` or `Y`. | Steven Lindahl (2026-12-31) | `test_ac10_confirm` |
| AC-11 | When a removal goes ahead, wgpeer shall take the peer out of the server config, apply the change without restarting the interface, and delete the peer's saved client config. | Steven Lindahl (2026-12-31) | `test_ac11_remove` |
| AC-12 | When the operator runs `list`, wgpeer shall show each peer's name, address, and minutes since the last handshake, or `never`. | Steven Lindahl (2026-12-31) | `test_ac12_list` |
| AC-13 | When the operator runs `show NAME` or `qr NAME`, wgpeer shall print the saved client config as text or as a QR code; if there is none, it shall say so and exit 1. | Steven Lindahl (2026-12-31) | `test_ac13_show_qr` |
| AC-14 | If wgpeer is not run as root, `wg` or `wg-quick` is missing, the server config is missing, or it sets `SaveConfig = true`, then every command except help shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac14_preflight` |
| AC-15 | If a name is not 1 to 32 characters from `A-Z a-z 0-9 . _ -`, then wgpeer shall refuse it; `add` shall also refuse a name that starts with `-`. | Steven Lindahl (2026-12-31) | `test_ac15_name` |
| AC-16 | When `add` writes a client config, it shall use the endpoint, DNS, MTU, allowed IPs and keepalive from the settings file; if `ENDPOINT` is not set, it shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac16_settings` |
| AC-17 | If `--ip` is not a free address from .1 to .254 in the server's /24, `add` shall refuse and change nothing. | Steven Lindahl (2026-12-31) | `test_ac17_ip_check` |
| AC-18 | If the settings file is not owned by root, or others can write to it, every command except help shall refuse. | Steven Lindahl (2026-12-31) | `test_ac18_settings_file` |
| AC-19 | If applying a removal fails, `remove` shall leave the server config unchanged, try to restore the live peers, and exit 1. | Steven Lindahl (2026-12-31) | `test_ac19_remove_rollback` |
| AC-20 | If the server config can't be read unambiguously (including a PublicKey used twice or a peer without one), wgpeer shall name the line and change nothing; while a peer has the server's own key, wgpeer shall make no change except removing that peer. | Steven Lindahl (2026-12-31) | `test_ac20_ambiguous_config` |

**Known gaps:** none open. The tests use stand-ins for `wg` and `wg-quick`; real WireGuard is checked
by hand before a release.

## Dependencies
- `bash`: the language of the script.
- `wireguard-tools` (`wg`, `wg-quick`): WireGuard's own tools; all key generation and live changes.
- `awk`, `grep`, `sed`-class system tools: standard on the server; read and edit the config file.
- `qrencode` (optional): only for `qr`.
- `flock` (util-linux): standard on the server; stops two runs changing the config at once.
- CI only: ShellCheck (lint), shfmt (formatting, rule 03-70), bats-core (tests, rule 03-71) and
  `actions/checkout`, each pinned to a version.

External APIs: none, so there is no quota or running cost (01-26).

## Security
Threat model and misuse cases: [THREAT-MODEL.md](../02-designs/technical/THREAT-MODEL.md). The secrets
are plain text files under `/etc/wireguard`, meant to be readable by root only: the server config and
its backups (server private key, preshared keys) and `clients/NAME.conf` (client private key when
wgpeer generated it, preshared key).
A generated client private key stays on the server until the peer is removed (decided 2026-12-31).

## Privacy note (trigger `personal-data`, 02-08)
- **What:** the peer name the operator chooses (it may identify a person), date added, tunnel address
  and public key. `list` also reads the last handshake time from WireGuard and does not store it.
- **Why:** to tell devices apart, route to them, and see whether they connect.
- **Where:** `/etc/wireguard` on the operator's server. wgpeer sends none of it anywhere.
- **Kept:** until the peer is removed. Backups are kept with no time limit, so a removed person's
  name, address, public key and preshared key stay in them.
- **Deleted:** `remove NAME` deletes the entry and the saved client config. Backups are deleted by
  hand: they are kept until the operator deletes them (decided 2026-12-31).

## Approval record
The product owner confirms the criteria one by one (01-23).

| Date | Version | What was approved | Approved by |
|---|---|---|---|
| 2026-12-31 | 1.0 | Profile and triggers; AC-01 to AC-16; functional design; threat model with its ASVS statuses and known limits | Steven Lindahl |
| 2026-12-31 | 1.1 | Modernize plan: AC-15 changed; AC-17 to AC-20; shfmt and bats-core in CI; Lite kept after the scan | Steven Lindahl |
| 2026-12-31 | 1.2 | AC-20 extended after the review; review findings 1 to 16 to be corrected, 17 left | Steven Lindahl |

## Change log
| Date | Version | Change |
|---|---|---|
| 2026-12-31 | 0.1 (draft) | Baseline inferred from the existing code by svendahl:analyst |
| 2026-12-31 | 1.0 | Approved; open questions decided |
| 2026-12-31 | 1.2 | AC-20 covers repeated, missing and server's own keys |
| 2026-12-31 | 1.1 | AC-15 changed, AC-17 to AC-20 added; success measure; reason for checklist question 3 |
