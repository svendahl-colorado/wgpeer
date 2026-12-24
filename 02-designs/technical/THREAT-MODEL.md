# wgpeer: threat model (one page, Lite with `secrets`)

> svendahl core/02-design.md sections 5 and 6. Baseline from the code at cc71927, 2026-12-23.
> Every threat ID needs a test that names it; none exist yet (`modernize`).

## 1. What are we working on?

**Assets:** the server's WireGuard private key (in `wg0.conf` and every backup); generated client
private keys and preshared keys (in `clients/NAME.conf`); the integrity of `wg0.conf`, which
decides who can join the house VPN and which addresses they get; root on chopvpn.

**Adversaries:** a local non-root user or process on the server; someone who can write the
settings file; a mistaken operator input (a bad name, key or address); a copy of the disk or a
backup.

**Trust-boundary crossings:**

| Crossing (from -> to) | What crosses | Who controls each side | Check at the crossing |
|---|---|---|---|
| settings file -> wgpeer (root) | `/etc/wgpeer.conf` or `$WGPEER_CONF`, **sourced as bash** | whoever can write the file -> root | readable-file test only; no owner or mode check |
| operator arguments -> `wg0.conf` | name, `--pubkey`, `--ip` | operator (via sudo) -> root-owned config | name regex; key regex; `--ip` only checked for duplicates |
| wgpeer -> filesystem | private keys in client configs, backups, `wg0.conf.new` | root -> any user who can read `WG_DIR` | `umask 077` set in `add` only; `cp -p` for backups; `chmod --reference` after the `.new` file is written |
| wgpeer -> live interface | `wg syncconf` of the stripped config | root -> kernel | apply result checked; rollback on `add` only |

## 2. What can go wrong? (STRIDE per crossing)

- **Settings file:** Elevation of privilege and Tampering: any line in the file runs as root (M1).
- **Arguments:** Tampering: an `--ip` value with a newline or extra text is written into
  `AllowedIPs` unchecked (M3); names and keys are constrained by their regexes.
- **Filesystem:** Information disclosure: `remove` writes `wg0.conf.new` (with the server private
  key) under the caller's umask before `chmod`, so it can be briefly world-readable if `WG_DIR`
  itself is not 700 (M2); client private keys stay on the server by design without `--pubkey`.
- **Live interface:** Denial of service: a failed apply on `remove` is not rolled back; a bad
  config can take the VPN down until restored.
- Spoofing and Repudiation: not applicable beyond root (no network input, no users of its own).

## 3. What are we going to do about it?

| ID | Threat | STRIDE | Controls today | Tests |
|---|---|---|---|---|
| T01 | A writable settings file runs code as root | E, T | file in `/etc` (root-owned by install); README install steps | none yet |
| T02 | A key file or temporary file is readable by other users | I | `umask 077` and mode 600 in `add`; `cp -p` backups; relies on `WG_DIR` being 700 | none yet |
| T03 | Unvalidated `--ip` corrupts `wg0.conf` | T, D | duplicate check only; apply failure rolls back on `add` | none yet |

## 4. ASVS 5.0.0 Level 3 decisions

Not required at Lite (no ASVS checklist at Lite, 00-16).

## 5. Did we do a good enough job?

- Reviewed: approved with the baseline by Steven Lindahl, 2026-12-23 (no fresh-context review;
  not required at Lite).
- Every ID has a passing test: no; T01 to T03 have no tests.

## Known limits (accepted)

- One person writes and promotes code (OWASP A03); compensating controls (03-77): the approver
  reviews the agent's diffs and an independent review agent reviews each change.
- Without `--pubkey`, a client's private key exists on the server; the README says to prefer
  `--pubkey`.
