# Changelog

All notable changes to wgpeer are listed here. The format follows
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning 2.0.0](https://semver.org/). The script's `VERSION` matches the newest
heading below; the date is set when the release is tagged.

## [1.0.0] - Unreleased

### Added
- `--version` (AC-19).
- `KEEP_BACKUPS` setting: only the newest backups are kept, default 10 (AC-18).
- SPEC.md, THREAT-MODEL.md, WAIVERS.md, SECURITY.md and the svendahl process files.
- bats tests for every acceptance criterion and threat; CI with ShellCheck, shfmt, bats under
  kcov with a 90% changed-line gate, a test-weakening check and a gitleaks history scan.

### Changed
- A failed apply during `add` or `remove` restores the server config from this run's backup,
  re-applies it and removes any client config it wrote (AC-12).
- Every file wgpeer writes is owner-only from the start (`umask 077`).
- Changes are applied from the server config wgpeer edited, wherever `WG_DIR` points.

### Security
- The settings file is read only when root owns it and only root can write it, and only from
  an absolute path; every setting and `--ip` is checked against an allowlist.
- No more `bash -c` built from the interface name.
