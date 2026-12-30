# wgpeer: specification (Lite)

> Lite profile (svendahl core/profiles.md). One page. What the user sees is in
> [02-designs/functional/FUNCTIONAL.md](../02-designs/functional/FUNCTIONAL.md); the README is the
> user guide. Update this file in the same pull request as a change to the behaviour.

- **Status:** approved by Steven Lindahl, 2026-12-23 (baseline AC-01 to AC-15, written by
  `/svendahl initialize` from the code at cc71927; AC-16, AC-17 and the amended AC-09 approved with
  the modernize plan the same day)
- **Profile record (00-25):** lite; impact low (checklist question 1: a failure affects only the
  operator, and at worst a short, quickly undone VPN outage for family close to him); reason: a
  command run by hand on the operator's own server; approved by Steven Lindahl, 2026-12-23
- **Triggers:** secrets (it generates and writes WireGuard private keys and preshared keys, and
  reads the server config that holds the server's private key)
- **Checklist answers:** 1 yes; 2 to 8 no
- **Stacks:** bash, github-actions
- **Roles (00-27):** product owner, approver and release approver: Steven Lindahl; framework
  maintainer: Steven Lindahl

## Problem

Adding a WireGuard client to a `wg-quick` server by hand means generating keys, picking a free
address, editing `wg0.conf`, reloading and writing a matching client config. Each step can go
wrong (a duplicate address, a missing `Address` line, a reload that drops sessions), and a broken
`wg0.conf` takes the house VPN down. wgpeer does it in one checked step.

**Outcome:** any peer change is one command, and a failed apply never leaves the server on a
broken config. Checked by the bats suite on every pull request, and on chopvpn by the first live
`remove` and rollback on a test peer.

## Acceptance criteria

AC-01 to AC-15 were inferred by Claude Opus 5.5 from `wgpeer` at cc71927 and confirmed by the
product owner on 2026-12-23 (01-21, 01-23). Tests are in
`03-test-and-acceptance/tests/wgpeer.bats`; each test name starts with the ID it covers (02-04).

| ID | Criterion (EARS) | Source | Test |
|---|---|---|---|
| AC-01 | When the operator runs `add NAME` without `--pubkey`, wgpeer shall generate a keypair, take the lowest free address from .2 to .254 in the server's /24, append a `# peer: NAME (added DATE)` comment and a `[Peer]` block to the server config, apply it live with `wg syncconf`, and write the client config to `CLIENT_DIR/NAME.conf` with mode 600. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-01: add NAME generates keys ...` |
| AC-02 | When `add` is given `--pubkey KEY`, wgpeer shall use that key, store no private key, and put a placeholder in the client config's `PrivateKey` line. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-02: add --pubkey uses the given key ...` |
| AC-03 | If the public key does not match 43 base64 characters followed by `=`, wgpeer shall refuse to add the peer. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-03: add refuses a malformed public key`, `AC-03: add refuses a public key with a second line in it` |
| AC-04 | If the name, the address or the public key is already used by a peer in the server config, wgpeer shall refuse to add the peer. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | three `AC-04: add refuses ...` tests (name, address, key) |
| AC-05 | When `add` is given `--ip ADDR`, wgpeer shall use that address instead of the next free one. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-05: add --ip uses the given address` |
| AC-06 | When `add` is given `--psk`, wgpeer shall generate a preshared key and write it into both the server's and the client's `[Peer]` block. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-06: add --psk writes the preshared key ...` |
| AC-07 | Before changing the server config, wgpeer shall copy it to `wg0.conf.bak-YYYYMMDD-HHMMSS`, keeping its mode, and stop if the copy fails. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-07: add backs up the server config first ...`, `AC-07: add stops before changing the config when the backup fails` |
| AC-08 | If applying the change fails during `add`, wgpeer shall restore the backup it made and exit with an error; a failed `wg-quick strip` counts as a failed apply. | Steven Lindahl (2026-12-23); wording made exact in the review round, 2026-12-30 | `AC-08: a failed apply during add restores the backup ...`, `AC-08: ... not an older one`, the `T04: ...` strip tests |
| AC-09 | When the operator runs `remove NAME`, wgpeer shall ask for confirmation unless `--yes` is given, remove that peer's comment and `[Peer]` block, apply the change live and delete its saved client config; if applying fails, it shall restore the backup it made and exit with an error. | Steven Lindahl (2026-12-23); failure clause amended with the modernize plan | `AC-09: remove --yes removes the block ...`, `AC-09: remove asks first ...`, `AC-09: a failed apply during remove restores the backup ...`, `AC-09: remove applies a config without the removed peer`, `AC-09: removing a peer keeps the whole block ...`, `AC-09: remove matches the name exactly ...` |
| AC-10 | When the operator runs `list`, wgpeer shall print each peer's name, address and last handshake (minutes ago, or `never`). | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | two `AC-10: list shows ...` tests |
| AC-11 | When the operator runs `show NAME` or `qr NAME`, wgpeer shall print the saved client config as text or as a terminal QR code (`qr` needs `qrencode`). | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | `AC-11: show prints ...`, `AC-11: qr pipes ...` |
| AC-12 | If it is not run as root, `wg` or `wg-quick` is missing, the server config is missing, or the server config sets `SaveConfig = true`, wgpeer shall refuse to run any peer command. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | four `AC-12: a peer command refuses to run when ...` tests |
| AC-13 | If a peer name is not 1 to 32 characters from `A-Za-z0-9._-`, wgpeer shall refuse it. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | two `AC-13: add refuses a name ...` tests |
| AC-14 | If the server address is not a /24, or no address is free, or `ENDPOINT` is not set, `add` shall refuse to run. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | three `AC-14: add refuses ...` tests |
| AC-15 | wgpeer shall read its settings from `/etc/wgpeer.conf`, or the file named in `WGPEER_CONF`, with the defaults in FUNCTIONAL.md, subject to AC-16. | Steven Lindahl (2026-12-23); inferred by Claude Opus 5.5 | two `AC-15: ...` tests |
| AC-16 | If the settings file is not an absolute path, is a symbolic link, or it or any folder above it is not owned by root or is writable by group or others (a root-owned sticky folder excepted), wgpeer shall refuse to run without reading it; if `WG_IF` doesn't match `[a-zA-Z0-9_=+.-]{1,15}` or `WG_DIR` is not absolute, it shall refuse to run. | Steven Lindahl (2026-12-23), modernize plan (G1) | the `T01: ...` tests, two `AC-16: refuses ...` tests |
| AC-17 | If `add` is given an `--ip` that is not one address in the server's /24 ending in 2 to 254 with no leading zeros, or is the server's own address, wgpeer shall refuse it. | Steven Lindahl (2026-12-23), modernize plan (G2) | the `T03: ...` tests, two `AC-17: add refuses ...` tests |

**Out of scope:** IPv6 peer addresses, server addresses other than /24, editing an existing peer,
managing more than one interface per run, creating the server itself.

## Dependencies

- **bash** (the script uses `[[ ]]`, arrays of options, process substitution).
- **wireguard-tools** (`wg`, `wg-quick`): the only official tools for keys and live config; no
  alternative.
- **coreutils, awk, grep, seq**: present on every Fedora server.
- **qrencode** (optional): only for `qr`.
- **Development only, not installed with wgpeer:** bats-core v1.14.0 (tests; the bash stack's
  named tool, 03-71; approved 2026-12-23), ShellCheck v0.12.0 and shfmt v3.15.0 (lint and format,
  03-69, 03-70). CI pins all three by hash or commit.

## Security

- Threat model: [../02-designs/technical/THREAT-MODEL.md](../02-designs/technical/THREAT-MODEL.md).
- **Where the secrets live:** the server's private key and every peer's public key and preshared
  key are in `WG_DIR/WG_IF.conf` and its `.bak-*` copies; a generated client private key and
  preshared key are in `CLIENT_DIR/NAME.conf` (mode 600). Only root should be able to read
  `WG_DIR`.
- **Misuse cases (02-05):**
  - M1: someone who can write `/etc/wgpeer.conf` (or set `WGPEER_CONF`) puts shell commands in it;
    wgpeer sources the file as root.
  - M2: a local user reads a client private key or the server key from a config, backup or
    temporary file left readable.
  - M3: a malformed name, key or address is used to inject lines into `wg0.conf` and add an
    unintended peer or route.

## Approval record (01-23)

| Date | What | By |
|---|---|---|
| 2026-12-23 | Profile and triggers approved (lite, secrets) | Steven Lindahl |
| 2026-12-23 | Baseline approved: AC-01, AC-02, AC-03, AC-04, AC-05, AC-06, AC-07, AC-08, AC-09, AC-10, AC-11, AC-12, AC-13, AC-14, AC-15 as written (all inferred, none changed); FUNCTIONAL.md; THREAT-MODEL.md T01 to T03 (01-23, 02-16) | Steven Lindahl |
| 2026-12-23 | Modernize plan approved: AC-16 and AC-17 added, AC-09's failure clause amended, AC-15 made subject to AC-16 | Steven Lindahl |
| 2026-12-30 | Review round: AC-07 (stop on a failed backup) and AC-08 (the backup it made; a failed strip is a failed apply) reworded; threat T04 added | Steven Lindahl |
