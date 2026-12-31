# wgpeer: functional design

> What the user sees. The requirements are in [SPEC.md](../../01-requirements/SPEC.md). Update this
> file in the same PR as the code that changes the behavior. Baseline of the code on 2026-12-31.

## Commands and options
Run as root, for example `sudo wgpeer list`. Only help works without root.

| Command | Options and inputs | What the user gets | AC |
|---|---|---|---|
| `wgpeer add NAME` | `--pubkey KEY` (default: generate a key pair), `--ip ADDRESS` (default: next free), `--psk` (default: off) | the peer is live; `Added 'NAME' at ADDRESS. Client config: PATH` | AC-01 to AC-09, AC-15, AC-16 |
| `wgpeer remove NAME` | `--yes`, directly after the name, skips the question | the peer and its saved client config are gone; `Removed 'NAME'.` | AC-08, AC-10, AC-11 |
| `wgpeer list` | none | a table: NAME, IP, HANDSHAKE | AC-12 |
| `wgpeer show NAME` | none | the client config on screen, **including its keys** | AC-13 |
| `wgpeer qr NAME` | none; needs `qrencode` | the client config as a QR code, **including its keys** | AC-13 |
| `wgpeer help`, `-h`, `--help`, or no command | none | usage text | |

**Settings:** `/etc/wgpeer.conf`, or the file named in `WGPEER_CONF`. The README lists each setting
and its default. Only `ENDPOINT` is required, and only by `add`. The file is run as shell code with
the caller's rights, so only root should be able to change it.

## Behaviour
- **add:** checks the input; picks the address and keys; backs up the server config; adds a
  `# peer: NAME (added DATE)` comment and a `[Peer]` block; applies it with `wg syncconf`; then writes
  `clients/NAME.conf`. With `--pubkey` that file holds `<PASTE CLIENT PRIVATE KEY>`, which must be
  replaced on the device.
- **remove:** asks; backs up; deletes the comment and its `[Peer]` block; applies; deletes the saved
  client config.
- **Second run:** adding an existing name or removing a missing one is refused.
- **If interrupted:** the server config may already be changed while the live peers are not, and a
  `wg0.conf.new` file may be left behind. The backup from before the change is beside the server
  config as `wg0.conf.bak-YYYYMMDD-HHMMSS`.

## Errors
Messages start with `wgpeer: ` and go to standard error. Every error exits with 1.

| Situation | Message the user sees | What to do |
|---|---|---|
| not root | `run as root (sudo)` | use `sudo` |
| a tool is missing | `missing command: NAME` | install it |
| no server config | `PATH not found` | set up the server first; check `WG_IF` |
| `SaveConfig = true` | `SaveConfig=true is set; the file would be overwritten on shutdown. Set it to false first.` | check the file matches the live peers, then set it to `false` |
| bad name | `name must match [A-Za-z0-9._-], max 32 chars` | choose another name |
| `ENDPOINT` missing | `ENDPOINT not set in PATH` | set it in the settings file |
| duplicate | `peer 'NAME' already exists`, `ADDRESS already in use` or `public key already in use` | choose another, or remove the old peer |
| bad key | `invalid public key` | paste the 44-character key from the device |
| server is not a /24 | `only /24 server addresses supported (found 'ADDRESS')` | see Limits |
| subnet is full | `no free address in BASE.0/24` | remove a peer |
| unknown option to `add` | `unknown option OPTION` | see `wgpeer --help` |
| live change fails in `add` | `apply failed; restoring backup`, then `rolled back` | read the `wg` error above it |
| live change fails in `remove` | `apply failed; restore from PATH.bak-*` | the device may still have access: restore the backup, fix the cause, remove again |
| no such peer | `no peer named 'NAME'` | check `wgpeer list` |
| question not answered with `y` | `aborted` | nothing was changed |
| no saved client config | `no saved config for 'NAME'` | remove and add the peer again |
| unknown command | the usage text, on standard output | |

## Limits
- One server with an IPv4 /24 address, listed first in its `Address` line. Peers get one IPv4 address.
- Keep `WG_DIR` at `/etc/wireguard`: the live change always reads `/etc/wireguard/WG_IF.conf`.
- Peers written by hand need a `# peer: NAME` comment to have a name, with `PublicKey` before
  `AllowedIPs` and the IPv4 address first; otherwise addresses in use may not be seen.
- One run at a time: there is no lock.
- wgpeer never deletes backups.
- It does not install WireGuard, start the interface, change firewall or DNS settings, edit or rename
  a peer, or deliver the config to the device.
- The README says `add --pubkey` and `list` have been run on a live server, and that `remove`, `qr`,
  `--psk` and the rollback have only been run against stubbed commands.
