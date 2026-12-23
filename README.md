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

The problem it solves, its acceptance criteria and its quality requirements are in [SPEC.md](SPEC.md).

## What `add` does

1. Validates the peer name and refuses duplicates (name, address, public key).
2. Picks the next free address in the server's `/24`.
3. Generates a keypair (and a preshared key with `--psk`), or takes your `--pubkey`.
4. Backs up `wg0.conf` (keeping the newest `KEEP_BACKUPS`), appends a `[Peer]` block, and applies it with `wg syncconf`, so existing sessions stay up. If applying fails, or anything after it fails, it restores this run's backup, applies it again and removes any client config it wrote. `remove` rolls back the same way.
5. Writes a ready-to-import client config to `/etc/wireguard/clients/NAME.conf` (mode 600).

## Install

```sh
sudo install -m 755 wgpeer /usr/local/sbin/wgpeer
sudo install -m 644 wgpeer.conf.example /etc/wgpeer.conf
sudoedit /etc/wgpeer.conf        # set ENDPOINT (and DNS, MTU if you need them)
```

Requires bash, `wireguard-tools` and root. `qrencode` is optional.

## Configuration (`/etc/wgpeer.conf`)

Settings come from `/etc/wgpeer.conf`, or from the file `WGPEER_CONF` names. Without either, the defaults below apply. The file must be an absolute path, owned by root and writable only by root, and every value must pass its check; otherwise wgpeer stops before changing anything (AC-17). A `WGPEER_CONF` that names a missing file is an error, not a fall-back to the defaults.

| Setting | Meaning | Default |
|---|---|---|
| `WG_IF`, `WG_DIR` | interface name and config directory | `wg0`, `/etc/wireguard` |
| `ENDPOINT` | public `host:port` clients connect to (**required**) | none |
| `DNS` | DNS server written into client configs | none |
| `MTU` | optional MTU for client configs (try `1280` on restrictive networks) | none |
| `CLIENT_ALLOWED_IPS` | what clients route through the tunnel | `0.0.0.0/0, ::/0` |
| `KEEPALIVE` | client `PersistentKeepalive` seconds | `25` |
| `KEEP_BACKUPS` | how many `wg0.conf.bak-*` backups to keep (AC-18) | `10` |

## Limits and safety notes

- IPv4 `/24` server addresses only.
- Refuses to run if `SaveConfig = true` is set in the server config, because wg-quick would overwrite the edited file on shutdown. Confirm the file matches the live peers, then set it to `false`.
- Without `--pubkey` the client's private key briefly exists on the server and stays in the saved client config. Prefer `--pubkey` with a key generated on the client device.
- Use the exact endpoint name that resolves publicly. A server's own hostname often is not a public DNS record.
- Remember that a client config needs its `Address` line. A client with no address still completes the handshake but cannot pass traffic.

## Status

Developed and used against Fedora with `wireguard-tools` and `wg-quick@wg0`. `add --pubkey` and `list` have been run on a live server. `remove`, `qr`, `--psk` and the rollback path are covered by the bats tests in `test/` against stubbed `wg` commands, not on a live server. Run the tests with `sudo bats test/` (they need root, and touch only temporary directories) and try a release on a test server before relying on it.

## Acceptance criteria

AC-01 to AC-19, each with its priority, release, source and test: [SPEC.md](SPEC.md#acceptance-criteria-ears).

## Dependencies

- **bash**: the script language; kept because the job is a thin wrapper around `wg` commands (01-10 at Lite).
- **wireguard-tools** (`wg`, `wg-quick`): the official WireGuard tools; key generation, `wg-quick strip` and `wg syncconf` for live changes.
- **qrencode** (optional): only for `qr`.
- **coreutils, awk, grep, seq**: present on the target system (Fedora); used for parsing and backups.

## Security

Trigger `secrets` (core/profiles.md section 2). One-page threat model and misuse cases: [THREAT-MODEL.md](THREAT-MODEL.md).

- **Where secrets live:** client private keys (only when generated without `--pubkey`) and preshared keys in `/etc/wireguard/clients/NAME.conf`, created with umask 077; preshared keys also in `wg0.conf` and in each `wg0.conf.bak-*` backup, which keeps the original file's mode. The server's private key stays in `wg0.conf`; wgpeer reads only the server's public key.
- **Who can read them:** root, through the file modes above. wgpeer refuses to run as any other user, writes every file under `umask 077`, and reads its settings file only when root owns it and only root can write it.
- **Keys stay in files** because `wg-quick` reads them only from its config files (waiver 06-14 in [WAIVERS.md](WAIVERS.md)).

### Rotating keys

- **A peer's key:** generate a new key pair on the client device, then `sudo wgpeer remove NAME --yes` and `sudo wgpeer add NAME --pubkey NEWKEY`. With a generated key, the same two commands give a new client config to hand over.
- **A preshared key:** the same `remove` and `add --psk`.
- **The server's key:** outside wgpeer; every client config needs the new server public key afterwards (`remove` and `add` each peer, or edit each client's `[Peer] PublicKey`).

### If a key is exposed

1. Remove the exposed peer at once: `sudo wgpeer remove NAME --yes`. The peer can no longer connect after the live apply.
2. If a preshared key or the server's private key was in what leaked (for example a `wg0.conf.bak-*` copy), treat every peer in that file as exposed: rotate the server key and re-add each peer.
3. Delete stray copies: old backups (`KEEP_BACKUPS` bounds them), client configs already handed over (`/etc/wireguard/clients/NAME.conf`), screenshots of QR codes.
4. Add the peer back with a new key from the client device (`--pubkey`).

## svendahl

This project follows the svendahl development process. Its profile record (rule 00-25) is in
[SPEC.md](SPEC.md): profile **standard**, trigger **secrets**; product owner, approver and release
approver Steven Lindahl. Waivers: [WAIVERS.md](WAIVERS.md).

## License

MIT, see `LICENSE`.
