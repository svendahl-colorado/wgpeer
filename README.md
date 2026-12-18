# wgpeer

One-command peer management for a [`wg-quick`](https://www.wireguard.com/quickstart/) WireGuard server.

Adding a WireGuard client by hand means generating keys, picking a free address, editing `wg0.conf`, reloading, and writing a matching client config. `wgpeer` does all of it in one step.

- **Profile record (00-25):** lite; impact low (checklist: 1 yes, the operator runs it by hand and a bad edit is restored from the backup; 2 to 8 no); reason: a hand-run admin tool on the operator's own server; approved by Steven Lindahl, 2026-12-17
- **Triggers:** secrets (it generates and writes WireGuard private and preshared keys)
- **Roles (00-27):** product owner, approver and release approver: Steven Lindahl

This project follows the [svendahl](AGENTS.md) process at the Lite profile; this README is its spec and design.

## Problem

- **Who:** the admin of a small `wg-quick` WireGuard server who adds and removes client devices.
- **Evidence:** each manual add takes several error-prone steps (keys, a free address, editing `wg0.conf`, reload, the client config); a missing `Address` line or a wrong endpoint leaves a client that handshakes but passes no traffic.
- **Cost of not solving it:** broken client configs and live-server edits that can drop existing sessions.

```console
# wgpeer add alice                 # keys, next free IP, server config, live reload, client config
# wgpeer add pc --pubkey <KEY>     # client generated its own key (preferred)
# wgpeer list
NAME                 IP              HANDSHAKE
alice                10.6.0.2        3 min ago
pc                   10.6.0.3        never
# wgpeer qr alice                  # client config as a QR code (needs qrencode)
# wgpeer remove alice
```

## What `add` does

1. Validates the peer name and refuses duplicates (name, address, public key).
2. Picks the next free address in the server's `/24`.
3. Generates a keypair (and a preshared key with `--psk`), or takes your `--pubkey`.
4. Backs up `wg0.conf`, appends a `[Peer]` block, and applies it with `wg syncconf`, so existing sessions stay up. If applying fails, it restores the backup.
5. Writes a ready-to-import client config to `/etc/wireguard/clients/NAME.conf` (mode 600).

## Install

```sh
sudo install -m 755 wgpeer /usr/local/sbin/wgpeer
sudo install -m 644 wgpeer.conf.example /etc/wgpeer.conf
sudoedit /etc/wgpeer.conf        # set ENDPOINT (and DNS, MTU if you need them)
```

Requires bash, `wireguard-tools` and root. `qrencode` is optional.

## Configuration (`/etc/wgpeer.conf`)

| Setting | Meaning | Default |
|---|---|---|
| `WG_IF`, `WG_DIR` | interface name and config directory | `wg0`, `/etc/wireguard` |
| `ENDPOINT` | public `host:port` clients connect to (**required**) | none |
| `DNS` | DNS server written into client configs | none |
| `MTU` | optional MTU for client configs (try `1280` on restrictive networks) | none |
| `CLIENT_ALLOWED_IPS` | what clients route through the tunnel | `0.0.0.0/0, ::/0` |
| `KEEPALIVE` | client `PersistentKeepalive` seconds | `25` |

## Limits and safety notes

- IPv4 `/24` server addresses only.
- Refuses to run if `SaveConfig = true` is set in the server config, because wg-quick would overwrite the edited file on shutdown. Confirm the file matches the live peers, then set it to `false`.
- Without `--pubkey` the client's private key briefly exists on the server and stays in the saved client config. Prefer `--pubkey` with a key generated on the client device.
- Use the exact endpoint name that resolves publicly. A server's own hostname often is not a public DNS record.
- Remember that a client config needs its `Address` line. A client with no address still completes the handshake but cannot pass traffic.

## Acceptance criteria

Each AC has a source: `<product owner> (YYYY-MM-DD)` | `inferred by <agent>` | `external (URL)`. An inferred AC is not built on until the product owner confirms it (01-21, 01-23). Each AC gets a test that names it (02-04); tests are in `test/wgpeer.bats` (bats-core, run as root with stubbed `wg`).

| ID | Criterion (EARS) | Source | Test |
|---|---|---|---|
| AC-01 | When `add NAME` is run with a name that does not match `[A-Za-z0-9._-]{1,32}`, wgpeer shall refuse and change nothing. | Steven Lindahl (2026-12-17) | `ac01: ...` (4 tests) in `test/wgpeer.bats` |
| AC-02 | When `add` is given a name, address or public key already in the server config, wgpeer shall refuse and change nothing. | Steven Lindahl (2026-12-17) | `ac02: ...` (6 tests) in `test/wgpeer.bats` |
| AC-03 | When `add` is run without `--ip`, wgpeer shall pick the lowest free host address in the server's `/24`, and shall refuse any other prefix length. | Steven Lindahl (2026-12-17) | `ac03: ...` (2 tests) in `test/wgpeer.bats` |
| AC-04 | When `add` changes the server config, wgpeer shall back it up first and apply it with `wg syncconf`; if applying fails, it shall restore the backup and exit non-zero. | Steven Lindahl (2026-12-17) | `ac04: add restores the backup...` in `test/wgpeer.bats` |
| AC-05 | When `add` finishes, wgpeer shall write `CLIENT_DIR/NAME.conf` with mode 600, including the `Address`, `Endpoint` and server public key. | Steven Lindahl (2026-12-17) | `ac05: the client config...` in `test/wgpeer.bats` |
| AC-06 | When `add` is given `--pubkey`, wgpeer shall store no private key on the server. | Steven Lindahl (2026-12-17) | `ac06: with --pubkey...` in `test/wgpeer.bats` |
| AC-07 | When `remove NAME` is run without `--yes`, wgpeer shall ask for confirmation; on yes it shall remove only that peer's block and its saved client config, and apply live. | Steven Lindahl (2026-12-17) | `ac07: ...` (2 tests) in `test/wgpeer.bats` |
| AC-08 | While the server config sets `SaveConfig = true`, or wgpeer is not run as root, wgpeer shall refuse to run `add`, `remove`, `list`, `show` or `qr`. | Steven Lindahl (2026-12-17) | `ac08: ...` (2 tests) in `test/wgpeer.bats` |
| AC-09 | When `add` is given an `--ip` that is not a host address (2 to 254) in the server's `/24`, or is the server's own address, wgpeer shall refuse and change nothing. | Steven Lindahl (2026-12-17) | `ac09_t02: ...` (9 tests) and `ac09: a valid --ip ...` in `test/wgpeer.bats` |
| AC-10 | When `remove` changes the server config and applying it fails, wgpeer shall restore the backup and exit non-zero. | Steven Lindahl (2026-12-17) | `ac10: ...` (5 tests) in `test/wgpeer.bats` |
| AC-11 | If the config file (`/etc/wgpeer.conf` or `$WGPEER_CONF`) is not owned by root, or is writable by group or others, wgpeer shall refuse to load it and exit non-zero. | Steven Lindahl (2026-12-17) | `ac11_t01: ...` (4 tests) and `ac11: ...` (2 tests) in `test/wgpeer.bats` |
| AC-12 | When `remove NAME` names no existing peer, wgpeer shall exit non-zero and change nothing. | Steven Lindahl (2026-12-17) | `ac12: ...` (2 tests) in `test/wgpeer.bats` |

## Dependencies

- **bash**: the script language; present on every target server.
- **wireguard-tools** (`wg`, `wg-quick`): the official WireGuard tools; the only way to generate keys and apply config live.
- **qrencode** (optional): only for `wgpeer qr`.
- **shfmt v3.15.0** (development only): formats `wgpeer` (`shfmt -i 2`); CI fails on a difference.
- **bats-core v1.14.0** (tests only, not needed to run wgpeer): the bash test framework the svendahl bash rules name; CI installs it from its signed git tag.

## Security

Trigger `secrets`: the one-page threat model is [THREAT-MODEL.md](THREAT-MODEL.md). Secrets live in `/etc/wireguard/wg0.conf` (the server key and preshared keys) and, when `add` runs without `--pubkey`, in `/etc/wireguard/clients/NAME.conf` (the client private key); both are readable by root only.

## Status

Developed and used against Fedora with `wireguard-tools` and `wg-quick@wg0`. `add --pubkey` and `list` have been run on a live server. `remove`, `qr`, `--psk` and the rollback path have only been exercised against stubbed `wg` commands, not on a live server. Run `shellcheck wgpeer` and the tests (`sudo env "PATH=$PATH" bats test/`, which use stubbed `wg` commands and never touch a real interface), and try it on a test server before relying on it.

**Upgrading from a version before 2026-12-17:** backups made by older versions kept the server config's file mode. If `wg0.conf` was ever readable by group or others, run `sudo chmod go-rwx /etc/wireguard/wg0.conf.bak-*`.

## License

MIT, see `LICENSE`.
