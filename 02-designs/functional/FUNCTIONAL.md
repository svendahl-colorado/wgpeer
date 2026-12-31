# wgpeer: functional design

> What the user sees. The requirements are in [SPEC.md](../../01-requirements/SPEC.md). Update this
> file in the same PR as the code that changes the behavior. Baseline of the code on 2026-12-31.

## Commands and options
Run as root, for example `sudo wgpeer list`. Only help works without root.

| Command | Options and inputs | What the user gets | AC |
|---|---|---|---|
| `wgpeer add NAME` | `--pubkey KEY` (default: generate a key pair), `--ip ADDRESS` (default: next free), `--psk` (default: off) | the peer is live; `Added 'NAME' at ADDRESS. Client config: PATH` | AC-01 to AC-09, AC-15 to AC-18, AC-20 |
| `wgpeer remove NAME` | `--yes`, directly after the name, skips the question | the peer and its saved client config are gone; `Removed 'NAME'.` | AC-08, AC-10, AC-11, AC-18 to AC-20 |
| `wgpeer list` | none | a table: NAME, IP, HANDSHAKE | AC-12, AC-18, AC-20 |
| `wgpeer show NAME` | none | the client config on screen, **including its keys** | AC-13 |
| `wgpeer qr NAME` | none; needs `qrencode` | the client config as a QR code, **including its keys** | AC-13 |
| `wgpeer help`, `-h`, `--help`, or no command | none | usage text | |

**Settings:** `/etc/wgpeer.conf`, or the file named in `WGPEER_CONF`. The README lists each setting
and its default. Only `ENDPOINT` is required, and only by `add`. The file is run as shell code, as root,
so every command except help first checks that root owns it and nobody else can write it. `help`
does not read it, so its text shows the default paths.

## Behaviour
- **add:** checks the input; picks the address and keys; then makes the change (below) and writes
  `clients/NAME.conf`. With `--pubkey` that file holds `<PASTE CLIENT PRIVATE KEY>`, which must be
  replaced on the device.
- **remove:** asks; then makes the change (below) and deletes the saved client config.
- **A change:** wgpeer builds the new server config beside the old one, checks that `wg-quick strip`
  accepts both, backs up the old one (`wg0.conf.bak-YYYYMMDD-HHMMSS-XXXXXX`), applies the new one with `wg syncconf`, checks that the live
  peers match it, and only then renames it into place. If any step fails, the server config is not
  touched and the old peers are applied again. Peers added by hand with `wg set` are not in the file,
  so a change removes them. Before a change, a server config, backup or client config that others can
  read is set to mode 600, with a message, and `clients/` to 700.
- **Second run:** adding an existing name or removing a missing one is refused.
- **If interrupted:** once the live change starts, a hangup or Ctrl-C is ignored until the command
  ends. `kill -9` or a power cut can still leave the live peers and the file different (a restart makes
  the file win), and for `add` can lose the new client key: check `wg show` against `wgpeer list`, and
  remove and add the peer again. A `.wgpeer.*` directory may be left in `WG_DIR`; it holds keys, is
  readable by root only and can be deleted.

## Errors
Messages start with `wgpeer: ` and go to standard error. Every error exits with 1.

| Situation | Message the user sees | What to do |
|---|---|---|
| not root | `run as root (sudo)` | use `sudo` |
| a tool is missing | `missing command: NAME` | install it |
| no server config | `PATH not found` | set up the server first; check `WG_IF` |
| `SaveConfig = true` | `SaveConfig=true is set; the file would be overwritten on shutdown. Set it to false first.` | check the file matches the live peers, then set it to `false` |
| bad name | `name must match [A-Za-z0-9._-], max 32 chars` | choose another name |
| unsafe settings file | `PATH must be owned by root; refusing to run it`, or `PATH can be written by others ...` | `chown root` and `chmod 644` it |
| bad `WG_IF` or `WG_DIR` | `WG_IF is not a valid interface name`, or `WG_DIR must be a full path` | correct the setting |
| `ENDPOINT` missing | `ENDPOINT not set in PATH` | set it in the settings file |
| duplicate | `peer 'NAME' already exists`, `ADDRESS already in use` or `public key already in use` | choose another, or remove the old peer |
| bad key | `invalid public key`, or `that is the server's own public key` | paste the 44-character key from the device |
| name starts with `-` | `a name cannot start with -` | choose another name |
| option without a value | `OPTION needs a value` | give the value |
| bad `--ip` | `--ip must be an address from BASE.1 to BASE.254 that is not the server's own` | choose a free address |
| server is not a /24 | `only /24 server addresses supported (found 'ADDRESS')` | see Limits |
| subnet is full | `no free address in BASE.0/24` | remove a peer |
| unknown option to `add` | `unknown option OPTION` | see `wgpeer --help` |
| live change fails | `apply failed; the old peers were restored and nothing was changed` | read the `wg` error above it, fix the cause, run the command again |
| the old peers can't be restored either | `... the live peers may differ from PATH` | check `wg show`; a removed device may still have access |
| `wg-quick strip` fails, or the config has no `PrivateKey` | `wg-quick strip cannot use the server config; nothing was changed` | fix the server config |
| another run is changing the config | `another wgpeer run is changing DIR; try again` | wait, then run it again |
| key used twice, or a peer without a key | `PATH line N: REASON; nothing was changed` | fix that line |
| a peer has the server's own key | `a peer in PATH has the server's own public key; remove that peer first ...` | `wgpeer remove` it, or delete it from the file |
| `remove` gets anything besides the name and `--yes` | `remove takes one name and --yes; unknown: ARGUMENT` | remove one peer per command |
| the settings file named by `WGPEER_CONF` is missing | `PATH not found` | correct the path |
| the settings file fails while loading | `PATH failed to load; nothing was changed` | fix the file |
| the client config can't be written | `the peer is live but PATH could not be written, so its key is lost ...` | remove the peer and add it again |
| `qrencode` fails | `qrencode failed` | read its error |
| no such peer | `no peer named 'NAME'` | check `wgpeer list` |
| name used twice | `more than one peer is named 'NAME'; rename one in PATH` | rename one in the server config |
| the config can't be read for certain | `PATH line N: REASON; nothing was changed` | fix that line |
| question not answered with `y` | `aborted` | nothing was changed |
| no saved client config | `no saved config for 'NAME'` | remove and add the peer again |
| unknown command | the usage text, on standard output | |

## Limits
- One server with an IPv4 /24 address, listed first in its `Address` line. Peers get one IPv4 address.
- The server config needs its `PrivateKey` line; a key loaded by `PreUp` is not supported.
- Every `[Interface]` address counts as used; the first one names the /24.
- In an error from `wg`, anything that looks like a key is shown as `[hidden]`.
- A peer written by hand gets a name from a `# peer: NAME` comment directly above `[Peer]` (no blank
  line) or inside its block. A comment anywhere else, two names on one peer or a second `PublicKey`
  is refused. An address inside another peer's /25 to /31 range counts as used. `list` shows the
  first address of each peer.
- One changing run at a time (`add`, `remove`); a second one is refused.
- wgpeer never deletes backups.
- It does not install WireGuard, start the interface, change firewall or DNS settings, edit or rename
  a peer, or deliver the config to the device.
- The tests use stand-ins for `wg` and `wg-quick`; behaviour on real WireGuard is checked by hand
  before a release.
