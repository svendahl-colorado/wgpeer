# wgpeer: threat model

> svendahl core/02-design.md §5. Lite profile with the `secrets` trigger: one page. Baseline
> written 2026-12-23 from the current code by claude-opus-5-5; describes what the code does
> today. Approved as written by Steven Lindahl, 2026-12-23 (02-16). Every threat ID needs a test that names it (02-11).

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
| C1 operator arguments -> root script | peer name, `--pubkey`, `--ip`, `--psk`, `--yes` | operator -> root | name regex (AC-04); public key regex (AC-09); duplicates refused (AC-06); `--ip` checked only for duplicates |
| C2 settings file -> root shell | `/etc/wgpeer.conf` or the `WGPEER_CONF` file, run with `source` | file owner -> root | readable check only; installed as root-owned 644 (README Install) |
| C3 script -> files on disk | `wg0.conf` edits, `wg0.conf.bak-*`, `clients/NAME.conf` | root -> anyone who can read the disk | umask 077 for client configs (AC-13); backups keep the source file's mode |
| C4 script -> running interface | `wg syncconf` with the stripped config | root -> kernel / VPN users | backup first (AC-11); restore on failure during `add` only (AC-12) |
| C5 server -> client device | client config via `show` (terminal text) or `qr` (terminal QR) | root -> the operator's screen and the client device | none beyond root (AC-01) |

## 2. What can go wrong? (STRIDE per crossing)

| Crossing | S | T | R | I | D | E |
|---|---|---|---|---|---|---|
| C1 | - | a crafted `--ip` value written into `wg0.conf` | no log of who ran it beyond sudo's log | - | a bad entry breaks the interface on apply | - |
| C2 | - | changed settings file | - | - | - | anything in the file runs as root |
| C3 | - | - | - | private or preshared keys read from client configs, backups or a disk copy | - | - |
| C4 | - | - | - | - | a failed `remove` apply leaves the interface out of step with the file | - |
| C5 | - | - | - | key shown on screen, in scrollback or in a photo of the QR code | - | - |

**Misuse cases (02-05):**
- M1: a local non-root user tries to read a generated client private key or a preshared key.
- M2: someone who can write `/etc/wgpeer.conf`, or set `WGPEER_CONF` for a root run, adds a command that then runs as root.
- M3: the operator pastes a malformed `--ip` or key, and the edit takes the VPN down for everyone.
- M4: someone with an old disk image or backup reads `wg0.conf.bak-*` files with preshared keys.

## 3. What are we going to do about it? (top three, controls as the code stands)

| ID | Threat | STRIDE | Controls today | Tests |
|---|---|---|---|---|
| T01 | Disclosure of a client private key or preshared key from a client config or a backup (M1, M4) | I | root-only run (AC-01); umask 077 on client configs (AC-13); `--pubkey` mode keeps no private key (AC-08); backups keep `wg0.conf`'s mode | none yet (`test_t01_...`) |
| T02 | Code run as root from the sourced settings file (M2) | E, T | file installed root-owned 644; readable check only | none yet (`test_t02_...`) |
| T03 | A bad edit takes the VPN down for its users (M3) | D, T | input checks (AC-04, AC-06, AC-07, AC-09); backup before every change (AC-11); restore on a failed `add` apply (AC-12) | none yet (`test_t03_...`) |

## 4. ASVS 5.0.0 Level 3 decisions

Not applicable at Lite; the ASVS chapters named by the `secrets` trigger (V11, V13) are checked in
the project review (stage 3).

## 5. Did we do a good enough job?

- Reviewed: Steven Lindahl (approver), 2026-12-23, approved as written; no fresh-context review at Lite.
- Every ID has a passing test: no; T01 to T03 have no tests yet.

## Known limits (accepted)

- One person writes and promotes code (OWASP A03). Compensating controls (03-77): the approver
  reviews the agent's diffs and a fresh-context review runs before merge.
- wgpeer is a hand-run tool for a single operator; anyone with root on the server can read every
  key regardless of wgpeer.
