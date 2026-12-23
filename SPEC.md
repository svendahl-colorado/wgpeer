# wgpeer: specification

> Functional design and requirements: why wgpeer exists and what it does. Standards: svendahl
> core/01-planning.md §2 and 02-design.md §2. Update it in the same PR as the code that changes the
> behaviour, and add a change-log line. Usage and install stay in [README.md](README.md).

- **Status:** v3 approved by Steven Lindahl, 2026-12-23: AC-17 reworded after the change review (v2: AC-01..AC-19 and QR-01..QR-03 one by one; v1: baseline, one answer)
- **Profile record (00-25):**
  - **Profile:** standard (raised from lite on 2026-12-23, judgement point J-1 of the stage 3 review)
  - **Impact answers:** question 1 yes; **question 2 yes**: family devices depend on the VPN whose `wg0.conf` wgpeer edits, so a bad change takes their VPN down; questions 3 to 8 no. Worst credible result: the family VPN is down until the operator restores `wg0.conf` from a backup at the console.
  - **Reason:** "When in doubt, choose the higher profile" (core/profiles.md §1); others depend on what the tool changes.
  - **Approved by:** Steven Lindahl, 2026-12-23; re-checked when a trigger is added. Earlier record: lite, approved 2026-12-23 (stage 1).
- **Triggers:** secrets (generates WireGuard private and preshared keys and writes client configs that hold them)
- **Roles (00-27):** product owner, approver, release approver and framework maintainer: Steven Lindahl

## Problem

- **Who has it:** the operator of a small `wg-quick` WireGuard server (here, a home VPN that family devices use).
- **Evidence it exists:** adding a peer by hand takes six manual steps (keys, a free address, editing `wg0.conf`, reload, client config, handing it over); a missed `Address` line or a wrong endpoint leaves a client that handshakes but passes no traffic. Source: inferred by claude-opus-5-5 (2026-12-23) from the README.
- **Cost of not solving it:** a few peers a year; a bad hand edit has taken the VPN down until it was fixed from the console. Source: Steven Lindahl (2026-12-23).

## Outcome and success measure

- **Outcome:** adding a peer is one command with no hand edits.
- **Measure:** no VPN outage caused by a peer change in the 6 months after v1.0.0, checked from the operator's notes and `wg0.conf.bak-*` history at the first quarterly review after that date.
- **Post-launch result:** (after release)

## Goals

- Add, list, show and remove peers of one `wg-quick` interface in one command each.
- Never leave the running interface or `wg0.conf` half-changed.

## Non-goals

- IPv6 or non-`/24` server address plans.
- Managing more than one interface per config file, or the server's own keys.
- Delivering client configs to devices (the operator hands them over).

## Stakeholders

| Stakeholder | Kind | Needs or forbids | Captured by |
|---|---|---|---|
| Operator (Steven Lindahl) | user, operator | one-step changes; no hand edits; secrets readable only by root | AC-01..AC-19 |
| Family members' devices | data subject (their peer's keys and names) | the VPN keeps working through every change; their keys never leave the server unprotected | AC-11, AC-12, AC-13, T01 |
| WireGuard (`wireguard-tools`) | provider | the `wg-quick` config format; `SaveConfig` must be off for edits to stick | AC-03, AC-11 |
| GitHub | provider | hosting of the public repo; no keys, IPs or domain names in it | 03-05 (gitleaks in CI) |

## Users and roles

| Role | Who | Can do |
|---|---|---|
| root operator | Steven Lindahl, via `sudo` | every command |
| any other user | — | nothing (AC-01) |

## Use cases

1. The operator adds a peer for a new device and hands over the client config or its QR code.
2. The operator lists peers and their last handshake to see who is connected.
3. The operator removes a peer for a lost or retired device.

## Misuse cases

See [THREAT-MODEL.md](THREAT-MODEL.md) (M1..M4, T01..T03).

## Quality requirements

| ID | Kind | Requirement |
|---|---|---|
| QR-01 | Availability | If any step of `add` or `remove` fails after the server config changed, then wgpeer shall leave `wg0.conf` byte-identical to before and the running interface on its previous peers (AC-12). |
| QR-02 | Capacity | wgpeer shall manage up to 253 peers per interface (the free addresses of a `/24`, AC-07). |
| QR-03 | Maintainability | Each PR shall keep 90% of its changed lines covered by the bats tests (04-10). |

Removed, with reasons: performance and latency SLOs (an interactive root CLI run a few times a
year; no critical path to budget); load model (Enterprise only); quota and spend (no external API
or model); accessibility (no web UI); privacy retention (backups are bounded by AC-18 instead).

## Constraints

- Runs as root on the WireGuard server (Fedora with `wireguard-tools`); bash, coreutils, awk.
- Keys live in the files `wg-quick` reads; no vault interface (waiver 06-14 in [WAIVERS.md](WAIVERS.md)).
- A single bash script (waiver 03-72).

## Assumptions

| Assumption | How it will be checked | By when |
|---|---|---|
| The server config uses one IPv4 `/24` `Address` | AC-07 refuses anything else | each `add` |
| `SaveConfig` stays `false` | AC-03 refuses to run otherwise | each run |

## Acceptance criteria (EARS)

"Commands that change or read peers" are `add`, `remove`, `list`, `show` and `qr`. Each test is
named after the IDs it covers; `docs/traceability.md` (generated, 03-105) lists the tests for each AC.

| ID | Requirement | Priority | Release | Source | Test |
|---|---|---|---|---|---|
| AC-01 | If a command that changes or reads peers is run without root, then wgpeer shall exit with an error and change nothing. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-02 | If `wg` or `wg-quick` is missing, or the server config file does not exist, then wgpeer shall exit with an error and change nothing. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-03 | If the server config sets `SaveConfig = true`, then wgpeer shall refuse to run and say why. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-04 | If a peer name is not 1 to 32 characters from `A-Z a-z 0-9 . _ -`, then `add`, `remove`, `show` and `qr` shall refuse it. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-05 | If `ENDPOINT` is not set, then `add` shall refuse and change nothing. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-06 | If the name, the address or the public key of a new peer is already in the server config, then `add` shall refuse and change nothing. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-07 | When `add` runs without `--ip`, wgpeer shall give the peer the lowest free address from .2 to .254 in the server's `/24`, skipping the server's own address, and shall refuse if the server address is not a `/24` or no address is free. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-08 | When `add` runs without `--pubkey`, wgpeer shall generate a key pair and write the private key into the client config; with `--pubkey`, the client config shall hold a placeholder instead of a private key. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-09 | If a public key is not 43 base64 characters followed by `=`, then `add` shall refuse it. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-10 | Where `--psk` is given, `add` shall generate a preshared key and write it to both the server config and the client config. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-11 | When `add` or `remove` changes the server config, wgpeer shall first save a timestamped backup of it, then apply the change to the running interface without dropping existing sessions. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-12 | If applying fails during `add` or `remove`, then wgpeer shall restore the server config from the backup it just made, re-apply it, remove any client config it wrote, and exit with an error. | must | v1.0.0 | Steven Lindahl (2026-12-23), changed per 07-09 (G-04); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-13 | When `add` succeeds, wgpeer shall write `CLIENT_DIR/NAME.conf`, readable only by root, with the address, the optional DNS and MTU, the server's public key, the endpoint, the allowed IPs and the keepalive. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-14 | When `remove NAME` runs, wgpeer shall ask for confirmation unless `--yes` is given, remove that peer's comment line and `[Peer]` block, keep the file's permissions, apply the change and delete the peer's client config. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-15 | When `list` runs, wgpeer shall print each peer's name, address and minutes since the last handshake, or `never`. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-16 | When `show NAME` or `qr NAME` runs, wgpeer shall print the saved client config as text or as a terminal QR code, and shall exit with an error if there is no saved config (or, for `qr`, no `qrencode`). | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-17 | The tool shall read its settings from `/etc/wgpeer.conf`, or from the file named in `WGPEER_CONF`, and use the defaults in the README's Configuration table when `/etc/wgpeer.conf` does not exist. If `WGPEER_CONF` is set but its file is not readable, or the settings file is not an absolute path, is not owned by root, is writable by anyone but root, or holds a setting outside its allowlist, then wgpeer shall exit with an error and change nothing. | must | v1.0.0 | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23); confirmed one by one (2026-12-23); reworded v3 (2026-12-23) | [traceability](docs/traceability.md) |
| AC-18 | When `add` or `remove` saves a backup, wgpeer shall keep only the newest `KEEP_BACKUPS` backups (default 10) and delete the older ones. | should | v1.0.0 | Steven Lindahl (2026-12-23), G-12; confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |
| AC-19 | When run with `--version`, wgpeer shall print its version and exit 0. | should | v1.0.0 | Steven Lindahl (2026-12-23), G-14; confirmed one by one (2026-12-23) | [traceability](docs/traceability.md) |

## Data classification

| Data | Sensitivity | Where it lives | Protection |
|---|---|---|---|
| Server private key | secret | `wg0.conf` (wgpeer reads only the public key) | root, mode 600; waiver 06-14 |
| Peer private keys (without `--pubkey`) | secret | `CLIENT_DIR/NAME.conf` | root, mode 600, umask 077 (AC-13, T01) |
| Preshared keys | secret | `wg0.conf`, backups, client configs | root, mode 600; backups bounded (AC-18) |
| Peer names and tunnel addresses | internal | `wg0.conf`, client configs | root only |
| Endpoint host | internal | `/etc/wgpeer.conf` | never in the repo |

## Open questions

None.

## Approval record

| Version | Date | Approved by | What was reviewed |
|---|---|---|---|
| v1 | 2026-12-23 | Steven Lindahl | AC-01..AC-17 baseline and THREAT-MODEL.md, "as written" in one answer (stage 1) |
| v2 | 2026-12-23 | Steven Lindahl | AC-01..AC-19 one by one, in five questions of up to four ticks each (01-23, G-11); QR-01..QR-03; profile standard |
| v3 | 2026-12-23 | Steven Lindahl | AC-17 new wording (strict settings file), chosen from two drafts after `/svendahl review change` finding M1 |

## Change log

| Date | ACs added / changed / removed | Reason | Approved by |
|---|---|---|---|
| 2026-12-23 | AC-01..AC-17 moved from README; Priority and Release added | profile raised to standard (J-1); 01-20 | Steven Lindahl |
| 2026-12-23 | AC-12 changed: restore, re-apply and clean up on failure in `add` and `remove` | G-04 (`remove` had no rollback); 07-09 | Steven Lindahl |
| 2026-12-23 | AC-18 added (backup retention) | G-12 | Steven Lindahl |
| 2026-12-23 | AC-19 added (`--version`) | G-14 | Steven Lindahl |
| 2026-12-23 | AC-17 changed: an explicit `WGPEER_CONF` must be readable; the settings file must be absolute, root-owned, writable only by root and pass the allowlists | G-02 code had outgrown the wording (review M1); a mistyped `WGPEER_CONF` no longer falls back to the defaults; 07-09 | Steven Lindahl |
