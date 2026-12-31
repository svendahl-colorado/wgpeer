# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-30

### Security

- Refuse a settings file that anyone but root could change: a relative path, a symbolic link, or a
  file or any folder above it not owned by root or writable by group or others. The file is
  sourced as root, so this was a path to root code execution. `WG_IF` must match wg-quick's
  pattern and `WG_DIR` must be absolute.
- `--ip` must be one address in the server's /24 (2 to 254, no leading zeros, not the server's
  own); a newline or a second route could otherwise be written into `wg0.conf`.
- `umask 077` is set once at the start, so `remove` no longer writes `wg0.conf.new`, which holds
  the server private key, under the caller's umask.
- A failed or empty `wg-quick strip` no longer reaches `wg syncconf`, which would have dropped
  every peer while wgpeer reported success; strip now reads the file in `WG_DIR` that wgpeer
  edits, not always `/etc/wireguard`.

### Fixed

- A failed apply during `remove` now restores the backup; `add` restores the backup this run made
  instead of the most recently touched file.
- The duplicate checks in `add` and the peer lookup in `remove` could give a wrong answer under
  `pipefail` (ShellCheck SC2337).
- A failed backup copy stops `add` and `remove` before the config is changed.
- Peer names are matched exactly: `remove a.b` no longer matches a peer named `axb`.

### Added

- A bats-core test suite for every acceptance criterion and threat (`03-test-and-acceptance/tests`).
- `SECURITY.md`, Dependabot updates for GitHub Actions, and `CODEOWNERS`.
- README: a Keys section (generate, store, rotate, prune backups, after an exposure).

### Changed

- The script is formatted with shfmt. CI pins actions/checkout, ShellCheck, shfmt and bats-core by
  commit or hash, and runs the tests.

[Unreleased]: https://github.com/svendahl-colorado/wgpeer/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/svendahl-colorado/wgpeer/releases/tag/v1.0.0
