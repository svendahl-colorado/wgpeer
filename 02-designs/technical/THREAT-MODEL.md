# wgpeer: threat model

> One page (Lite with the `secrets` and `personal-data` triggers; svendahl core/02-design.md section
> 5). Update it with every design change. Baseline 2026-12-31; updated with the fixes the same day.

## 1. What are we working on?
**Assets:** the server private key; client private keys; preshared keys; access to the VPN; peer names
and addresses of family or friends.
**Adversaries:** another account or service on the server; someone with a lost device, a backup or a
copy of the disk; someone who sees the screen or the message that carries a client config; a
compromised dependency. Root on the server is trusted.

**The secret's path:**
| Secret | Created by | Stored in | Leaves by | Destroyed by |
|---|---|---|---|---|
| Server private key | the operator, outside wgpeer | `wg0.conf`; copied to each `wg0.conf.bak-*` and briefly to the staging directory `.wgpeer.*` | `wg-quick strip` to `wg syncconf`, through a pipe | the operator; wgpeer never deletes backups |
| Client private key (no `--pubkey`) | `wg genkey` on the server | `clients/NAME.conf` | `show`, `qr`, or the operator copying the file | `remove` |
| Client private key (`--pubkey`) | the client device | never on the server | never | the device |
| Preshared key (`--psk`) | `wg genpsk` on the server | `wg0.conf`, its backups, `clients/NAME.conf` | as for both files above | `remove`, except in backups |

**Trust-boundary crossings:**
| Crossing (from -> to) | What crosses | Who controls each side | Check at the crossing |
|---|---|---|---|
| C1 command line -> root process | name, address, public key | operator -> root | name, key and address format; the address is in the server's /24 |
| C2 settings file -> root process | shell code, run as root | whoever can write the file -> root | owned by root and not writable by others, checked on the open file that is then run; `sudo` drops `WGPEER_CONF` |
| C3 root process -> disk | all stored secrets, peer names | root -> anyone the file modes allow | file modes |
| C4 root process -> `wg`, `wg-quick`, kernel | the whole live configuration | root -> kernel | exit status of `wg-quick strip` and `wg syncconf`; the input has a `PrivateKey`; the live peers match the file afterwards; keys in `wg` errors are hidden |
| C5 server -> client device | client config with its keys | operator -> family or friend | none; the operator chooses the channel |
| C6 code host -> server | the script itself | GitHub, CI -> root | the operator's review; CI runs lint and tests with tools pinned by commit or checksum |

## 2. What can go wrong? (STRIDE on each crossing)
| Crossing | S | T | R | I | D | E |
|---|---|---|---|---|---|---|
| C1 | address of the server or another device (T05) | bad values in the config (T05) | who ran it is only in the `sudo` log | keys never pass as arguments | wrong peer edited (T05) | needs root already |
| C2 | - | changed settings (T04) | - | code could read keys (T04) | bad settings stop the tool | code runs as root (T04) |
| C3 | stolen key used as a device (T01) | needs root | date added only | keys and names read (T01) | backups fill the disk (low) | - |
| C4 | - | file and live state differ (T02, T03) | - | - | all peers dropped (T02) | removed device keeps access (T03) |
| C5 | stolen config used as the device (T06) | - | - | keys seen on the way (T06) | - | - |
| C6 | - | changed script (review, 03-77) | git history | - | - | runs as root once installed |

**Misuse cases:**
| ID | Misuse | Threat |
|---|---|---|
| M1 | Another account on the server reads a config, backup or temporary file and copies a key | T01 |
| M2 | A device is lost; the operator removes it, but it can still connect | T03 |
| M3 | Someone who can write the settings file gets their code run as root | T04 |
| M4 | A mistyped address or name takes over another device's address or leaves the wrong peer in place | T05 |
| M5 | A config or QR code is photographed, or stays in terminal history or a chat | T06 |

## 3. What are we going to do about it?
T01 to T03 are the top three. "Gap" marks a control that is missing or incomplete today.

| ID | Threat | STRIDE | Controls now, and gaps | Test needed | Exists now |
|---|---|---|---|---|---|
| T01 | Another local account reads keys at rest | I, S | Everything wgpeer writes is owner-only from creation; `add` and `remove` tighten a server config, backup, client file or client folder that others can read | `test_t01_no_secret_file_readable_by_others`: every file holding a key, temporary ones included, is owner-only from creation | yes |
| T02 | A failed live change drops peers, or leaves file and live state different | T, D | The new config is checked and applied before it replaces the old one; on failure the old peers are applied again and the file is untouched; a lock stops two runs at once | `test_t02_failed_apply_changes_nothing`: with `wg-quick strip` or `wg syncconf` failing, nothing is sent live and the file is unchanged | yes |
| T03 | A removed device keeps access | E | `remove` changes the file only after the live change worked and the live peers match; names are matched exactly, and an ambiguous config or name is refused | `test_t03_remove_revokes_or_reports`: `Removed` is printed only when the peer is gone from file and live config | yes |
| T04 | Code in the settings file runs as root | E, T | The README installs it owned by root with mode 644, and wgpeer refuses any other owner or a file others can write | `test_t04_refuses_unsafe_settings_file`: a settings file others can write is refused | yes |
| T05 | Bad input creates or edits the wrong peer | S, T | Name, key and address formats; exact duplicate checks; `add` refuses names that start with `-` | `test_t05_hostile_input_refused`: the server's address, addresses outside the /24, malformed addresses and option-like names are refused | yes |
| T06 | Keys leak on the way to the device | I, S | `--pubkey` keeps the private key off the server; keys are not passed as arguments; only `show` and `qr` are meant to print them | `test_t06_keys_only_in_show_and_qr`: output and errors of `add`, `remove` and `list` contain no private or preshared key | yes |

If a key may have been exposed (06-17, 07-19): for a client, `remove` the peer and `add` it with a new
key; for the server, replace its key and every client config, and delete old backups.

## 4. ASVS 5.0.0: V11 and V13
wgpeer has no cryptography of its own; `wg` and the kernel do it. Statuses approved 2026-12-31.

| ASVS item | Status | Reason or compensating control |
|---|---|---|
| 11.1.1 (key policy and life cycle) | waived (docs/WAIVERS.md, until 2027-12-31) | The path above is a start. A generated client private key is held by two parties, server and device; `--pubkey` avoids it. Retention: until the peer is removed (SPEC) |
| 11.1.2 (key inventory) | met by this file | The secret's path table; review it with each change |
| 11.2.1, 11.5.1, 11.6.1 (validated implementation, randomness, key generation) | met | Keys come only from `wg genkey`, `wg pubkey` and `wg genpsk` |
| 11.2.2 (agility) | accepted | WireGuard fixes its algorithms; keys are replaced by `remove` and `add` |
| 11.2.3, 11.3.1 to 11.3.3, 11.4.1, 11.4.3 (strength, ciphers, hashes) | n/a | Chosen by WireGuard, not by this code |
| 11.4.2, 11.4.4 (passwords) | n/a | No passwords |
| 13.1.1 (communication needs) | met | wgpeer opens no network connection; it calls local tools only |
| 13.2.1, 13.2.3 to 13.2.5 (service credentials, outbound allowlists) | n/a | No back-end services and no outbound calls |
| 13.2.2, 13.3.2 (least privilege) | met | Root is needed to change WireGuard; key files are owner-only (T01) |
| 13.3.1 (secrets management) | waived | Plain files, because `wg-quick` reads its keys from one (docs/WAIVERS.md, until 2027-12-31) |
| 13.4.1 (no source control data deployed) | met | The README installs the single script |
| 13.4.2 to 13.4.5 (debug, web server) | n/a | No web server or debug mode |
| Level 3: 13.3.1 hardware clause, 13.3.3 | not adopted (proposed) | wgpeer relies on `wg-quick` and its key file; root-only files compensate |
| Level 3: 13.1.4, 13.3.4 (rotation) | defer (proposed) | Replace on exposure or a lost device, plus the yearly review of 06-17 |
| Level 3: 11.1.4 (migration plan) | defer (proposed) | Follows WireGuard |

## 5. Did we do a good enough job?
- Reviewed: approver (Steven Lindahl), 2026-12-31; fresh-context review of the fixes 2026-12-31
- Every ID has a passing test: yes (`03-test-and-acceptance/tests/`); real WireGuard is checked by hand

## Known limits (accepted by the approver, 2026-12-31)
- Root on the server, or anyone with an unencrypted copy of its disk, can read every stored key.
- How a client config reaches the device is outside wgpeer.
- One person writes and promotes code. Compensating controls (03-77): the approver reviews the
  agent's diffs, and an independent review runs in a fresh context.
