# wgpeer: functional design

> What the user sees: commands, options, behaviour and errors. The requirements are in
> [01-requirements/SPEC.md](../../01-requirements/SPEC.md). Baseline written from the code at
> cc71927 on 2026-12-23, updated by the modernize batch on 2026-12-24; update it in the same pull
> request as a change to the behaviour.

## Commands and options

All commands except `help` need root and run the preflight checks (AC-12).

| Command | Options and inputs | What the user gets | AC |
|---|---|---|---|
| `wgpeer add NAME` | `--pubkey KEY`, `--ip ADDR`, `--psk` | a new `[Peer]` in the server config, applied live; client config in `CLIENT_DIR/NAME.conf` (600); message `Added 'NAME' at IP. Client config: PATH` | AC-01 to AC-08, AC-13, AC-14 |
| `wgpeer remove NAME` | `--yes` (skip the prompt) | the peer's block removed and applied live; its client config deleted; `Removed 'NAME'.` | AC-07, AC-09 |
| `wgpeer list` | none | table `NAME  IP  HANDSHAKE` | AC-10 |
| `wgpeer show NAME` | none | the saved client config on stdout | AC-11 |
| `wgpeer qr NAME` | none | the saved client config as an ANSI QR code | AC-11 |
| `wgpeer`, `-h`, `--help`, `help` | none | usage text (exit 0) | — |
| any other word | — | usage text (exit 1) | — |

**Settings** (`/etc/wgpeer.conf`, or `WGPEER_CONF`; AC-15):

| Setting | Default | Meaning |
|---|---|---|
| `WG_IF`, `WG_DIR` | `wg0`, `/etc/wireguard` | interface and config directory; server config is `WG_DIR/WG_IF.conf`, client configs in `WG_DIR/clients` |
| `ENDPOINT` | none (required by `add`) | public `host:port` in client configs |
| `DNS`, `MTU` | none | written into client configs when set |
| `CLIENT_ALLOWED_IPS` | `0.0.0.0/0, ::/0` | client `AllowedIPs` |
| `KEEPALIVE` | `25` | client `PersistentKeepalive` |

## Behaviour

Every run: set `umask 077`, check the settings file and every folder above it (AC-16), source the
checked path, then check `WG_IF` and `WG_DIR`.

`add`: check the name, refuse duplicates, pick or take the address, generate or check the key,
back up the server config, append the block, apply (run `wg-quick strip` on the
server config, stop if it fails or prints nothing, then `wg syncconf WG_IF` on its output, so
existing sessions stay up), then write the client config with the server's public key
from `wg show`. A second `add` with the same name is refused. If the apply fails, the backup this
run made is copied back. If the run is interrupted after the append and before the apply, the server config
holds the new block but the live interface doesn't; the next `add` sees the name as taken.

`remove`: confirm, back up, write the filtered config to `WG_IF.conf.new`, copy the mode, move it
into place, apply, delete the client config. If the apply fails, the backup this run made is copied
back and the client config is kept.

Backups (`WG_IF.conf.bak-*`) are never deleted by wgpeer.

## Errors

All errors print `wgpeer: <message>` on stderr and exit 1.

| Situation | Message | What to do |
|---|---|---|
| unsafe settings file (AC-16) | `settings file must be an absolute path: ...` / `... must not be a symbolic link: ...` / `PATH must be owned by root` / `PATH must not be writable by group or others` | `chown root:root` and `chmod go-w` the file and the folder named |
| bad `WG_IF` or `WG_DIR` (AC-16) | `WG_IF must match [a-zA-Z0-9_=+.-]{1,15} (wg-quick's rule)` / `WG_DIR must be an absolute path` | fix the settings file |
| not root | `run as root (sudo)` | rerun with sudo |
| missing tool | `missing command: wg` (or `wg-quick`, `qrencode`) | install wireguard-tools or qrencode |
| no server config | `/etc/wireguard/wg0.conf not found` | check `WG_IF`, `WG_DIR` |
| `SaveConfig = true` | `SaveConfig=true is set; ...` | confirm the file matches the live peers, set it to false |
| bad name | `name must match [A-Za-z0-9._-], max 32 chars` | pick another name |
| duplicate | `peer 'NAME' already exists` / `IP already in use` / `public key already in use` | pick another name, address or key |
| bad key | `invalid public key` | paste the client's public key exactly |
| bad `--ip` (AC-17) | `--ip must be an address in 10.6.0.0/24, such as 10.6.0.10` / `--ip must end in 2 to 254` / `--ip is the server's own address` | pick an address in the server's /24 |
| no endpoint | `ENDPOINT not set in /etc/wgpeer.conf` | set it |
| not /24, or full | `only /24 server addresses supported ...` / `no free address in ...` | — |
| backup copy failed | `backup failed: PATH.bak-...` | free disk space; nothing was changed |
| apply failed on add or remove | `apply failed; restoring PATH.bak-...` then `rolled back` | check `wg-quick strip` output; the file is back as it was |
| rollback copy failed | `rollback failed; restore PATH.bak-... by hand` | copy that backup over `wg0.conf` |
| unknown peer | `no peer named 'NAME'` / `no saved config for 'NAME'` | check `wgpeer list` |

## Limits

IPv4 /24 only; one interface per run; a peer is found by its `# peer:` comment, so peers added by
hand without one show as `(unnamed)` and can't be removed by name; `show` and `qr` only work for
peers whose client config was saved; tested live only for `add --pubkey` and `list` (README); the
other paths are covered by the bats suite with stubbed `wg`.
