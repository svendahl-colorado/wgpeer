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
2. Picks the next free address in the server's `/24`, or checks your `--ip`.
3. Generates a keypair (and a preshared key with `--psk`), or takes your `--pubkey`.
4. Builds the new `wg0.conf` beside the old one, backs up the old one, and applies the new one with `wg syncconf`, so existing sessions stay up. Only then does the new file replace the old one. If anything fails, the file is unchanged and the old peers are applied again.
5. Writes a ready-to-import client config to `/etc/wireguard/clients/NAME.conf` (mode 600).

## Install

```sh
sudo install -m 755 wgpeer /usr/local/sbin/wgpeer
sudo install -m 644 wgpeer.conf.example /etc/wgpeer.conf
sudoedit /etc/wgpeer.conf        # set ENDPOINT (and DNS, MTU if you need them)
```

Requires bash, `wireguard-tools`, `flock` and root. `qrencode` is optional. `/etc/wgpeer.conf` runs as root, so wgpeer refuses it unless root owns it and nobody else can write it.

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
- The server config needs its `PrivateKey` line; a key loaded by `PreUp` is not supported.
- A peer you write by hand gets a name from a `# peer: NAME` comment directly above `[Peer]` or inside its block. If wgpeer can't tell which peer a comment names, it says which line and changes nothing.
- A change applies the file, so peers added only with `wg set` are dropped.
- Refuses to run if `SaveConfig = true` is set in the server config, because wg-quick would overwrite the edited file on shutdown. Confirm the file matches the live peers, then set it to `false`.
- Without `--pubkey` the client's private key is made on the server and stays in the saved client config until you remove the peer. Prefer `--pubkey` with a key generated on the client device.
- Use the exact endpoint name that resolves publicly. A server's own hostname often is not a public DNS record.
- Remember that a client config needs its `Address` line. A client with no address still completes the handshake but cannot pass traffic.

## Keys: lost devices, leaks and review

- **Lost or stolen device:** `wgpeer remove NAME`, then check with `wg show` that its key is gone. Delete old backups (`wg0.conf.bak-*`), which still hold its preshared key, and add the device again if you want it back; it gets new keys.
- **Exposed server key:** replace `PrivateKey` in the server config, restart the interface, give every client the new public key, and delete old backups.
- **Once a year:** read `wgpeer list`, remove devices nobody uses, and delete backups you no longer need.

## Status

Developed and used against Fedora with `wireguard-tools` and `wg-quick@wg0`. The tests run against stand-ins for `wg` and `wg-quick`, not real WireGuard: try `add`, `add --psk` and `remove` on a test server before relying on a new version. Report security problems as [SECURITY.md](SECURITY.md) says.

## License

MIT, see `LICENSE`.
