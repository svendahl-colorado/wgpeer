# wgpeer: threat model (one page, Lite with `secrets`)

> svendahl core/02-design.md sections 5 and 6. Baseline from the code at cc71927, approved
> 2026-12-23; updated by the modernize batch (G1 to G5) on 2026-12-24. Every threat ID has a test
> that names it (`03-test-and-acceptance/tests/wgpeer.bats`). T04 was added by the review round on
> 2026-12-30.

## 1. What are we working on?

**Assets:** the server's WireGuard private key (in `wg0.conf` and every backup); generated client
private keys and preshared keys (in `clients/NAME.conf`); the integrity of `wg0.conf`, which
decides who can join the house VPN and which addresses they get; root on chopvpn.

**Adversaries:** a local non-root user or process on the server; someone who can write the
settings file or a folder above it; a mistaken operator input (a bad name, key or address); a copy
of the disk or a backup.

**Communication (ASVS 13.1.1):** wgpeer makes no network calls. It runs `wg` and `wg-quick`,
changes the live interface through `wg syncconf`, and reads and writes files under `WG_DIR` and the
settings file. Optional: `qrencode` for `qr`.

**Key inventory (ASVS 11.1.2):**

| Key | Made by | Where it lives | Who can read it | Used for |
|---|---|---|---|---|
| server private key | the operator, when the server was set up | `WG_DIR/WG_IF.conf` and every `.bak-*` copy | root (mode 600) | the server's identity; never leaves the server |
| peer public keys | `wg pubkey`, or the client (`--pubkey`) | `wg0.conf` | root | authenticating each peer |
| client private key (without `--pubkey`) | `wg genkey` | `clients/NAME.conf` until `remove` | root (mode 600) and the client | the client's identity |
| preshared key (`--psk`) | `wg genpsk` | `wg0.conf`, its backups and `clients/NAME.conf` | root and the client | an extra symmetric layer per peer |

Algorithms are WireGuard's fixed set (Curve25519, ChaCha20-Poly1305, BLAKE2s); wgpeer does no
cryptography itself.

**Trust-boundary crossings:**

| Crossing (from -> to) | What crosses | Who controls each side | Check at the crossing |
|---|---|---|---|
| settings file -> wgpeer (root) | `/etc/wgpeer.conf` or `$WGPEER_CONF`, **sourced as bash** | whoever can write the file or a folder above it -> root | absolute path, not a symbolic link; the file and every folder up to `/` owned by root and not writable by group or others (a root-owned sticky folder is allowed); the resolved, checked path is sourced; then `WG_IF` must match wg-quick's pattern and `WG_DIR` must be absolute |
| operator arguments -> `wg0.conf` | name, `--pubkey`, `--ip` | operator (via sudo) -> root-owned config | name regex; key regex; `--ip` must be one host, .2 to .254, in the server's /24, no leading zeros, not the server's own address |
| wgpeer -> filesystem | private keys in client configs, backups, `wg0.conf.new` | root -> any user who can read `WG_DIR` | `umask 077` set once at the start; `cp -p` for backups; `chmod --reference` on the `.new` file |
| wgpeer -> live interface | `wg syncconf` of the stripped config | root -> kernel | `wg-quick strip` runs first on `SERVER_CONF` and its failure or empty output fails the apply; apply result checked; on failure both `add` and `remove` restore the backup this run made |

## 2. What can go wrong? (STRIDE per crossing)

- **Settings file:** Elevation of privilege and Tampering: any line in the file runs as root (M1),
  so a writable file or folder, or a swap between the check and the source, means root code.
- **Arguments:** Tampering: an `--ip` value with a newline or extra text would write extra lines
  into `wg0.conf` (M3); names and keys are constrained by their regexes.
- **Filesystem:** Information disclosure: a key file written under a loose umask can be read by
  other users (M2); client private keys stay on the server by design without `--pubkey`.
- **Live interface:** Denial of service: a failed apply that left the edited file in place could
  take the VPN down at the next restart; and `wg syncconf` given empty input (a failed `wg-quick
  strip` inside `<(...)`) is no error: it asks the kernel to replace all peers with none and zero
  the key and port (wireguard-tools v1.0.20260223 `setconf.c`, `config.c`; kernel effect inferred).
- Spoofing and Repudiation: not applicable beyond root (no network input, no users of its own).

## 3. What are we going to do about it?

| ID | Threat | STRIDE | Controls | Tests |
|---|---|---|---|---|
| T01 | A settings file someone else can change runs code as root | E, T | `check_settings_file` (G1): path, owner and mode of the file and every folder up to `/`; the checked path is sourced | `T01: refuses a settings file writable by group or others`, `... in a folder writable by others`, `... not owned by root`, `... given as a relative path`, `... that is a symbolic link`, `... when a folder higher up is writable by others`, `T01: the settings file is not sourced when it is refused`, `T01: allows a root-owned sticky folder higher up`, `T01: sources the resolved path` |
| T02 | A key file or temporary file is readable by other users | I | `umask 077` at the start (G3); client configs 600; `cp -p` backups | `T02: remove writes files with umask 077, whatever the caller's umask`, `T02: add writes the client config and its folder owner-only` |
| T03 | An unvalidated `--ip` corrupts `wg0.conf` | T, D | `check_ip` (G2) | `T03: add refuses an --ip with a newline in it`, `... that adds a second route`, `... outside the server's /24`, `... with a leading zero`, `... the broadcast address .255` |
| T04 | A failed or empty `wg-quick strip` makes syncconf drop every peer while wgpeer reports success | D | `apply` strips first and fails on an error or empty output; the rollback restores the backup (review round, 2026-12-30) | `T04: a failed wg-quick strip during add rolls back ...`, `... during remove ...`, `T04: empty wg-quick strip output is a failed apply ...`, `T04: add applies the config in WG_DIR ...` |

## 4. ASVS 5.0.0 decisions (V11 and V13, Levels 1 and 2; trigger `secrets`, rule 03-10)

Read 2026-12-23 from the ASVS 5.0.0 chapter files (V11 Cryptography, V13 Configuration, Appendix
C). Level 3 items are out of scope at Lite.

| ASVS item | Level | wgpeer | Decision |
|---|---|---|---|
| 11.1.1 key management policy and lifecycle | 2 | README "Keys": generate, store, rotate, prune backups, after an exposure | met (G6) |
| 11.1.2 cryptographic inventory | 2 | key inventory in section 1 | met |
| 11.2.1 industry-validated implementations | 2 | all key operations are `wg genkey`, `genpsk`, `pubkey` (wireguard-tools) | met by design |
| 11.2.2 crypto agility | 2 | keys can be replaced (remove and add); algorithms are fixed by WireGuard | **accepted deviation**: no algorithm choice is WireGuard's design, outside wgpeer |
| 11.2.3 at least 128-bit security | 2 | Curve25519, 256-bit preshared keys | met by design |
| 11.3.1, 11.3.2, 11.3.3 approved ciphers and modes, authenticated encryption | 1, 1, 2 | ChaCha20-Poly1305 (Appendix C: approved) | met by design |
| 11.4.1, 11.4.3 approved hash functions | 1, 2 | BLAKE2s (Appendix C: approved); wgpeer hashes nothing | met by design |
| 11.4.2, 11.4.4 password storage and password-derived keys | 2 | no passwords | n/a |
| 11.5.1 CSPRNG with 128 bits of entropy | 2 | `wg genkey` uses getentropy/getrandom | met by design |
| 11.6.1 approved key generation | 2 | Curve25519 (Appendix C: approved) | met by design |
| 13.1.1 communication needs documented | 2 | section 1 | met |
| 13.2.2 least privilege for OS services | 2 | root is required for `wg syncconf` and `/etc/wireguard` | met |
| 13.2.4 allowlist of resources (file access) | 2 | the settings-file and `WG_IF`/`WG_DIR` checks | met (G1) |
| 13.3.1 secrets management solution | 2 | no secrets in source (secret scanning on; 0 keys in history); keys live in root-only 600 files, as wg-quick requires | **accepted deviation**: the OS file permissions are the store on a home server |
| 13.3.2 least privilege for secret assets | 2 | `umask 077` at the start | met (G3) |
| 13.4.1 no source-control metadata deployed | 1 | the README installs only the script | met |
| 13.4.2 debug modes off | 2 | no debug mode; never add `set -x` (it would print keys) | met |
| 13.2.1, 13.2.3, 13.2.5, 13.4.3 to 13.4.5 | 2 | no backend services, credentials, web server or endpoints | n/a |

## 5. Did we do a good enough job?

- Reviewed: baseline approved by Steven Lindahl, 2026-12-23; this update is reviewed in the
  modernize batch's review round.
- Every ID has a passing test: yes, T01 to T04 (`bats -r 03-test-and-acceptance/tests`).

## Known limits (accepted)

- One person writes and promotes code (OWASP A03); compensating controls (03-77): the approver
  reviews the agent's diffs and an independent review agent reviews each change.
- Without `--pubkey`, a client's private key exists on the server (ASVS 11.1.1 "not overshared");
  the README says to prefer `--pubkey`.
- Backups (`wg0.conf.bak-*`) keep old keys until pruned by hand (README "Keys").
