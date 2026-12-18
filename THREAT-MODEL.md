# wgpeer: threat model

> Standard: svendahl core/02-design.md sections 5 and 6. Lite profile with the `secrets` trigger,
> so one page only: the path the secrets take, each trust-boundary crossing, STRIDE on each crossing,
> the top three threats each with a test. Every threat ID needs at least one test that names it.
> Draft written by Claude on 2026-12-17 from the code in `wgpeer`; not yet reviewed.

## 1. What are we working on?

**Assets:** the server private key and the peer preshared keys in `/etc/wireguard/wg0.conf`; client
private keys in `/etc/wireguard/clients/NAME.conf` (only when `add` runs without `--pubkey`); the
integrity of `wg0.conf`, because every VPN client depends on it.

**Adversaries:** a local non-root user on the server; someone with a copy of the disk or of a
backup; a mistake by the operator (wrong arguments, a hand edit of `wg0.conf`).

**The path the secrets take:** `wg genkey` / `wg genpsk` (in memory, in shell variables) ->
appended to `wg0.conf` (preshared key) and written to `clients/NAME.conf` under `umask 077`
(client private key) -> shown on screen by `show` or `qr` -> deleted by `remove` (the client
config only; the timestamped `wg0.conf.bak-*` copies keep old preshared keys).

**Trust-boundary crossings:**

| Crossing (from -> to) | Data or command that crosses | Who controls each side | Check at the crossing |
|---|---|---|---|
| operator's arguments -> wgpeer | peer name, `--pubkey`, `--ip` | operator (via sudo) -> root | name regex; public key regex; `--ip` checked only for duplicates |
| `/etc/wgpeer.conf` -> wgpeer | settings, `source`d as root | whoever can write the file -> root | none in the script; relies on the file being root-owned |
| wgpeer -> `wg0.conf` and `wg syncconf` | new or removed `[Peer]` block | root -> the live WireGuard interface | backup first; rollback on a failed `add` |
| wgpeer -> `clients/NAME.conf` and the terminal | the client private key | root -> file / screen | `umask 077`; root needed for `show` and `qr` |

## 2. What can go wrong? (STRIDE on each crossing)

- **Tampering / elevation of privilege:** a non-root user who can write `/etc/wgpeer.conf` runs code
  as root, because the file is `source`d.
- **Tampering:** an `--ip` value with extra characters or a newline is written into `wg0.conf`
  unchecked; a bad edit could break every peer.
- **Information disclosure:** client private keys and old preshared keys stay on disk in
  `clients/` and in the `wg0.conf.bak-*` copies.
- **Denial of service:** a failed `wg syncconf` after `remove` leaves the edited file without an
  automatic rollback (`add` rolls back; `remove` only prints where the backup is).

## 3. What are we going to do about it?

| ID | Threat | STRIDE | Controls | Tests |
|---|---|---|---|---|
| T01 | A writable `/etc/wgpeer.conf` gives a local user code execution as root | E, T | README install step uses `install -m 644` as root; the script opens the config file once, checks the open file (through any symlink) and sources that same file, refusing one that is not a regular file and one that is not owned by root or is writable by group or others (AC-11) | `ac11_t01: ...` (4 tests) and `t01: a config path that is not a regular file...` in `test/wgpeer.bats` |
| T02 | An unvalidated `--ip` corrupts `wg0.conf` and drops every peer | T, D | `valid_ip`: a host address 2 to 254 in the server's /24, no leading zeros, not the server's own address (AC-09); literal duplicate checks; backup before the edit; `rollback` on a failed apply in `add` and `remove` restores the backup and applies it again, or says how to restore by hand; a failing `wg-quick strip` counts as a failed apply (AC-04, AC-10) | `ac09_t02: ...` (9 tests) in `test/wgpeer.bats` |
| T03 | Private and preshared keys stay readable on disk (client configs, `*.bak-*` copies) | I | script-wide `umask 077`, set again after the config is loaded so the config can't loosen it; backups are made owner-only whatever the server file's mode (README tells upgraders to tighten older backups); README prefers `--pubkey` | `t03: ...` (3 tests) in `test/wgpeer.bats` |

## 4. ASVS 5.0.0 Level 3 decisions

Not applicable at Lite without a project review; the `secrets` trigger brings ASVS V11 and V13
items in, to be listed by the first `review project`.

## 5. Did we do a good enough job?

- Reviewed: not yet (approver Steven Lindahl; a fresh-context reviewer).
- Every ID has a passing test: yes (`test/wgpeer.bats`, 2026-12-17).

## Known limits (accepted)

- One person writes and promotes code (OWASP A03). Compensating controls (03-77): the approver
  reviews the agent's diffs and a fresh-context review runs before a merge.
