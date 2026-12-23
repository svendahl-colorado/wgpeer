# wgpeer

One-command peer management for a [`wg-quick`](https://www.wireguard.com/quickstart/) WireGuard server.

Adding a WireGuard client by hand means generating keys, picking a free address, editing `wg0.conf`, reloading, and writing a matching client config. `wgpeer` does all of it in one step.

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

## Problem

- **Who:** the operator of a small `wg-quick` WireGuard server (here, a home VPN that family devices use).
- **Evidence:** adding a peer by hand takes six manual steps (keys, a free address, editing `wg0.conf`, reload, client config, handing it over); a missed `Address` line or a wrong endpoint leaves a client that handshakes but passes no traffic (see Limits). Source: inferred by claude-opus-5-5 (2026-12-23) from this README.
- **Cost of not solving it:** [NEEDS CLARIFICATION: how often peers are added, and what a broken hand edit has cost before. Recommended answer: "a few peers a year; a bad edit has taken the VPN down until fixed from the console".]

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

## Status

Developed and used against Fedora with `wireguard-tools` and `wg-quick@wg0`. `add --pubkey` and `list` have been run on a live server. `remove`, `qr`, `--psk` and the rollback path have only been exercised against stubbed `wg` commands, not on a live server. Run `shellcheck wgpeer` and try it on a test server before relying on it.

## Acceptance criteria

These describe what the code does today (baseline, 2026-12-23). The product owner approved all 17 as written on 2026-12-23 (01-21, 01-23). "Commands that change or read peers" are `add`, `remove`, `list`, `show` and `qr`.

| ID | Criterion (EARS) | Source | Test |
|---|---|---|---|
| AC-01 | If a command that changes or reads peers is run without root, then wgpeer shall exit with an error and change nothing. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-02 | If `wg` or `wg-quick` is missing, or the server config file does not exist, then wgpeer shall exit with an error and change nothing. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-03 | If the server config sets `SaveConfig = true`, then wgpeer shall refuse to run and say why. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-04 | If a peer name is not 1 to 32 characters from `A-Z a-z 0-9 . _ -`, then `add`, `remove`, `show` and `qr` shall refuse it. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-05 | If `ENDPOINT` is not set, then `add` shall refuse and change nothing. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-06 | If the name, the address or the public key of a new peer is already in the server config, then `add` shall refuse and change nothing. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-07 | When `add` runs without `--ip`, wgpeer shall give the peer the lowest free address from .2 to .254 in the server's `/24`, skipping the server's own address, and shall refuse if the server address is not a `/24` or no address is free. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-08 | When `add` runs without `--pubkey`, wgpeer shall generate a key pair and write the private key into the client config; with `--pubkey`, the client config shall hold a placeholder instead of a private key. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-09 | If a public key is not 43 base64 characters followed by `=`, then `add` shall refuse it. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-10 | Where `--psk` is given, `add` shall generate a preshared key and write it to both the server config and the client config. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-11 | When `add` or `remove` changes the server config, wgpeer shall first save a timestamped backup of it, then apply the change to the running interface without dropping existing sessions. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-12 | If applying fails during `add`, then wgpeer shall restore the latest backup and exit with an error; if it fails during `remove`, wgpeer shall exit with an error that names the backups. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-13 | When `add` succeeds, wgpeer shall write `CLIENT_DIR/NAME.conf`, readable only by root, with the address, the optional DNS and MTU, the server's public key, the endpoint, the allowed IPs and the keepalive. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-14 | When `remove NAME` runs, wgpeer shall ask for confirmation unless `--yes` is given, remove that peer's comment line and `[Peer]` block, keep the file's permissions, apply the change and delete the peer's client config. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-15 | When `list` runs, wgpeer shall print each peer's name, address and minutes since the last handshake, or `never`. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-16 | When `show NAME` or `qr NAME` runs, wgpeer shall print the saved client config as text or as a terminal QR code, and shall exit with an error if there is no saved config (or, for `qr`, no `qrencode`). | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |
| AC-17 | The tool shall read its settings from `/etc/wgpeer.conf`, or from the file named in `WGPEER_CONF`, when that file is readable, and use the defaults in the Configuration table otherwise. | inferred by claude-opus-5-5 (2026-12-23); confirmed by Steven Lindahl (2026-12-23) | none yet |

## Dependencies

- **bash**: the script language; kept because the job is a thin wrapper around `wg` commands (01-10 at Lite).
- **wireguard-tools** (`wg`, `wg-quick`): the official WireGuard tools; key generation, `wg-quick strip` and `wg syncconf` for live changes.
- **qrencode** (optional): only for `qr`.
- **coreutils, awk, grep, seq**: present on the target system (Fedora); used for parsing and backups.

## Security

Trigger `secrets` (core/profiles.md section 2). One-page threat model and misuse cases: [THREAT-MODEL.md](THREAT-MODEL.md).

- **Where secrets live:** client private keys (only when generated without `--pubkey`) and preshared keys in `/etc/wireguard/clients/NAME.conf`, created with umask 077; preshared keys also in `wg0.conf` and in each `wg0.conf.bak-*` backup, which keeps the original file's mode. The server's private key stays in `wg0.conf`; wgpeer reads only the server's public key.
- **Who can read them:** root, through the file modes above. wgpeer refuses to run as any other user.

## svendahl

This project follows the svendahl development process. Its profile record (rule 00-25):

- **Profile:** lite (impact low: checklist question 1; only the operator runs it, and a failure is a short outage fixed from the `wg0.conf` backup)
- **Triggers:** secrets (generates WireGuard private and preshared keys and writes client configs that hold them)
- **Checklist answers:** 1 yes; 2 to 8 no
- **Approved by:** Steven Lindahl, 2026-12-23
- **Roles:** product owner, approver, release approver and framework maintainer: Steven Lindahl
- **Baseline (setup, existing project stage 1):** Problem, acceptance criteria, Dependencies, Security and THREAT-MODEL.md written 2026-12-23 from the code. Approved by Steven Lindahl, 2026-12-23: AC-01 to AC-17 and THREAT-MODEL.md "as written", in one answer (01-23, 02-16). The `[NEEDS CLARIFICATION]` in Problem is still open.

## License

MIT, see `LICENSE`.
