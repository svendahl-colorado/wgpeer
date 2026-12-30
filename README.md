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

wgpeer runs its settings file as root code, so it refuses to start unless the file and every folder above it are owned by root and not writable by group or others (the `install` lines above do this). `WGPEER_CONF` can point to another file, as an absolute path.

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
- `--ip` must be an address in the server's `/24`, ending in 2 to 254, and not the server's own.
- If applying a change fails, wgpeer restores the backup it just made and exits with an error.

## Keys

- **Generate** a client's key on the client and pass `--pubkey`; then no client private key exists on the server. Without it, `wg genkey` makes one and it stays in `clients/NAME.conf` until `remove`.
- **Store:** every file wgpeer writes is owner-only (`umask 077`): `wg0.conf`, its backups and the client configs are mode 600 and readable only by root.
- **Rotate a peer's key:** `wgpeer remove NAME`, then `wgpeer add NAME --pubkey NEWKEY` (the address may change; pass `--ip` to keep it).
- **Rotate the server key** (wgpeer has no command for it): generate a key with `wg genkey`, replace `PrivateKey` in `wg0.conf`, restart `wg-quick@wg0` **from the LAN, not over the tunnel**, then give every client the new server public key (`wg pubkey`).
- **Prune backups:** each change leaves `wg0.conf.bak-YYYYMMDD-HHMMSS`, which keeps the keys of that moment, including removed peers'. Delete old ones by hand once the live config is known to be good.
- **After a suspected exposure:** rotate the exposed key first, then check the logs, then fix the cause. A key that was ever committed to git counts as exposed.

## Status

Developed and used against Fedora with `wireguard-tools` and `wg-quick@wg0`. `add --pubkey` and `list` have been run on a live server. `remove`, `qr`, `--psk` and the rollback path are covered by the bats suite against stubbed `wg` commands, not yet on a live server. Try them on a test peer before relying on them.

Tests: `sudo bats -r 03-test-and-acceptance/tests` on a Linux machine **without** `wireguard-tools` (the suite refuses to run where a real `wg` is installed). On Windows: `wsl -d Ubuntu -u root -- bats -r 03-test-and-acceptance/tests`. See [SECURITY.md](SECURITY.md) to report a vulnerability and [CHANGELOG.md](CHANGELOG.md) for changes.

## License

MIT, see `LICENSE`.
