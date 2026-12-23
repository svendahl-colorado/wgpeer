# wgpeer: threat model

> svendahl core/02-design.md §5. Standard profile (raised 2026-12-23) with the `secrets` trigger.
> Baseline written 2026-12-23 from the code by claude-opus-5-5 and approved as written by Steven
> Lindahl, 2026-12-23 (02-16); controls and tests updated in the stage 5 batch, 2026-12-23. Every
> threat ID needs a test that names it (02-11).

## 1. What are we working on?

wgpeer is a bash script that root runs by hand on the WireGuard server. It edits
`/etc/wireguard/wg0.conf`, applies it live with `wg syncconf`, and writes client configs to
`/etc/wireguard/clients/`.

**Assets:** client private keys (only when wgpeer generates them) and preshared keys; the
integrity of `wg0.conf`, which keeps the household VPN working; root on the server. The server's
private key is in `wg0.conf`, but wgpeer never reads or prints it (it uses only
`wg show <if> public-key`).

**Adversaries:** a non-root local user on the server; someone with a copy of the disk or of
`/etc/wireguard` backups; anyone who can write `/etc/wgpeer.conf` or set `WGPEER_CONF` for a root
run; a malformed argument pasted by the operator (for example a key or address copied from a
chat).

**Trust-boundary crossings:**

| Crossing (from -> to) | Data or command that crosses | Who controls each side | Check at the crossing |
|---|---|---|---|
| C1 operator arguments -> root script | peer name, `--pubkey`, `--ip`, `--psk`, `--yes` | operator -> root | name regex (AC-04); public key regex (AC-09); duplicates refused (AC-06); `--ip` must be a host in the server's /24, not the server (T03); options need a value |
| C2 settings file -> root shell | `/etc/wgpeer.conf` or the `WGPEER_CONF` file, run with `source` | file owner -> root | absolute path only; opened once, then root ownership and no group/other write checked on that descriptor before `source`; every setting checked against an allowlist (T02) |
| C3 script -> files on disk | `wg0.conf` edits, `wg0.conf.bak-*`, `clients/NAME.conf` | root -> anyone who can read the disk | `umask 077` for every file wgpeer writes (T01); backups bounded by `KEEP_BACKUPS` (AC-18) |
| C4 script -> running interface | `wg syncconf` with the stripped config | root -> kernel / VPN users | backup first (AC-11); the edited file itself is stripped and applied, never an empty result; restore, re-apply and clean up on any failure in `add` or `remove` (AC-12) |
| C5 server -> client device | client config via `show` (terminal text) or `qr` (terminal QR) | root -> the operator's screen and the client device | none beyond root (AC-01) |

## 2. What can go wrong? (STRIDE per crossing)

| Crossing | S | T | R | I | D | E |
|---|---|---|---|---|---|---|
| C1 | - | a crafted `--ip` value written into `wg0.conf` (now refused, T03) | no log of who ran it beyond sudo's log | - | a bad entry breaks the interface on apply | - |
| C2 | - | changed settings file | - | - | - | anything in the file runs as root |
| C3 | - | - | - | private or preshared keys read from client configs, backups or a disk copy | - | - |
| C4 | - | - | - | - | a failed apply leaves the interface out of step with the file (now rolled back, AC-12) | - |
| C5 | - | - | - | key shown on screen, in scrollback or in a photo of the QR code | - | - |

**Misuse cases (02-05):**
- M1: a local non-root user tries to read a generated client private key or a preshared key.
- M2: someone who can write `/etc/wgpeer.conf`, or set `WGPEER_CONF` for a root run, adds a command that then runs as root.
- M3: the operator pastes a malformed `--ip` or key, and the edit takes the VPN down for everyone.
- M4: someone with an old disk image or backup reads `wg0.conf.bak-*` files with preshared keys.

## 3. What are we going to do about it? (top three, controls as the code stands)

| ID | Threat | STRIDE | Controls today | Tests |
|---|---|---|---|---|
| T01 | Disclosure of a client private key or preshared key from a client config or a backup (M1, M4) | I | root-only run (AC-01); `umask 077` for the whole run; `--pubkey` mode keeps no private key (AC-08); backups bounded (AC-18) | `test/threats.bats` (T01 x2) |
| T02 | Code run as root from the sourced settings file (M2) | E, T | absolute path; ownership and mode checked on the open descriptor before `source`; settings allowlisted; no `bash -c` | `test/validation.bats` (T02 x6) |
| T03 | A bad edit takes the VPN down for its users (M3) | D, T | input checks (AC-04, AC-06, AC-07, AC-09, `--ip`, settings); backup before every change (AC-11); full rollback in `add` and `remove` (AC-12); the edited file is what gets applied | `test/validation.bats`, `test/apply.bats`, `test/backups.bats`, `test/threats.bats` (T03 x17) |

## 4. ASVS 5.0.0 Level 3 decisions

At Standard the ASVS chapter checklist (02-22) is on the deferred list for the second PR; the
chapters named by the `secrets` trigger (V11, V13) were checked in the project review (stage 3).

## 5. Did we do a good enough job?

- Reviewed: Steven Lindahl (approver), 2026-12-23, baseline approved as written; the stage 5 changes get a fresh-context review in `/svendahl review change`.
- Every ID has a test: yes, T01 to T03 (written 2026-12-23; first run in CI).

## Known limits (accepted)

- One person writes and promotes code (OWASP A03). Compensating controls (03-77): the approver
  reviews the agent's diffs and a fresh-context review runs before merge.
- wgpeer is a hand-run tool for a single operator; anyone with root on the server can read every
  key regardless of wgpeer.
