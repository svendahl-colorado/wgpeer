# Changelog

The format is based on [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), and this
project follows [Semantic Versioning 2.0.0](https://semver.org/).

## [Unreleased]

To be released as 2.0.0: some names, options and server configs accepted before are now refused.

### Added
- Tests with stand-ins for `wg` and `wg-quick`, a security policy and a bug form.

### Changed
- `add` refuses a name that starts with `-`.
- A server config is refused when it has no `PrivateKey` line, or when it isn't clear which peer a
  `# peer:` comment names.
- The settings file is refused unless root owns it and nobody else can write it.
- A server config with a `PublicKey` used twice or a peer without one is refused, and nothing but
  removing it is done while a peer has the server's own key.
- `remove` refuses extra arguments, and a `WGPEER_CONF` that does not exist is refused.
- `flock` is now required.

### Security
- `remove` could delete the wrong peer, or report success while the device kept access.
- A failed change could report success, leave the file and the live peers different, or drop peers.
- Files holding keys could be readable by other users.
- A settings file that others could write was run as root.
- A key in an error message from `wg` is hidden.
- Addresses and keys already in use, and addresses outside the /24, could be accepted.

## 1.0.0 - 2026-12-31 [YANKED]

Withdrawn the same day and its tag deleted. The number is not used again.
