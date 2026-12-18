#!/usr/bin/env bats
# Tests for wgpeer. Run as root (wgpeer refuses otherwise): sudo env "PATH=$PATH" bats test/
# Each test uses its own temporary WG_DIR and config; `wg` and `wg-quick` are stubs
# (test/stubs), so no real WireGuard interface is touched.

bats_require_minimum_version 1.14.0

setup() {
  WGPEER="$BATS_TEST_DIRNAME/../wgpeer"
  export PATH="$BATS_TEST_DIRNAME/stubs:$PATH"
  export WG_STUB_LOG="$BATS_TEST_TMPDIR/wg.log"
  WG_DIR="$BATS_TEST_TMPDIR/wireguard"
  SERVER_CONF="$WG_DIR/wg0.conf"
  mkdir -p "$WG_DIR"
  chmod 700 "$WG_DIR"
  printf '[Interface]\nAddress = 10.6.0.1/24\nListenPort = 51820\n' >"$SERVER_CONF"
  chmod 600 "$SERVER_CONF"
  export WGPEER_CONF="$BATS_TEST_TMPDIR/wgpeer.conf"
  printf 'WG_DIR=%q\nENDPOINT=%q\n' "$WG_DIR" "vpn.example.test:51820" >"$WGPEER_CONF"
  chown 0 "$WGPEER_CONF"
  chmod 644 "$WGPEER_CONF"
}

# A 43-character base64 body of one repeated letter plus "=", as wg prints keys.
key() { printf "$1%.0s" {1..43}; printf '='; }

add_peer() { # NAME IP PUBKEY: write a peer block the way wgpeer does
  printf '\n# peer: %s (added 2026-01-01)\n[Peer]\nPublicKey = %s\nAllowedIPs = %s/32\n' \
    "$1" "$3" "$2" >>"$SERVER_CONF"
}

conf_hash() { sha256sum "$SERVER_CONF" | cut -d' ' -f1; }

assert_ip_refused() { # IP: add must fail and leave wg0.conf and the interface alone
  local before
  before=$(conf_hash)
  run ! "$WGPEER" add bob --pubkey "$(key B)" --ip "$1"
  [ "$(conf_hash)" = "$before" ]
  run ! grep -q syncconf "$WG_STUB_LOG"
}

@test "ac09_t02: --ip outside the server /24 is refused" {
  assert_ip_refused 10.7.0.5
}

@test "ac09_t02: --ip with an octet over 255 is refused" {
  assert_ip_refused 10.6.0.300
}

@test "ac09_t02: --ip equal to the server address is refused" {
  assert_ip_refused 10.6.0.1
}

@test "ac09_t02: --ip network address .0 is refused" {
  assert_ip_refused 10.6.0.0
}

@test "ac09_t02: --ip broadcast address .255 is refused" {
  assert_ip_refused 10.6.0.255
}

@test "ac09_t02: --ip that is not an address is refused" {
  assert_ip_refused not-an-ip
}

@test "ac09_t02: --ip with a leading zero is refused" {
  assert_ip_refused 10.6.0.07
}

@test "ac09_t02: --ip ending in a backslash is refused" {
  assert_ip_refused '10.6.0.5\'
}

@test "ac09_t02: --ip with an embedded newline is refused" {
  assert_ip_refused $'10.6.0.5\nAllowedIPs = 0.0.0.0/0'
}

@test "ac09: a valid --ip in the server /24 is accepted" {
  run "$WGPEER" add bob --pubkey "$(key B)" --ip 10.6.0.7
  [ "$status" -eq 0 ]
  grep -qx 'AllowedIPs = 10.6.0.7/32' "$SERVER_CONF"
}

@test "ac10: remove restores the backup and exits non-zero when apply fails" {
  add_peer alice 10.6.0.2 "$(key A)"
  mkdir -p "$WG_DIR/clients"
  echo client >"$WG_DIR/clients/alice.conf"
  local before
  before=$(conf_hash)
  WG_STUB_FAIL_SYNC=1 run ! "$WGPEER" remove alice --yes
  [ "$(conf_hash)" = "$before" ]
  [ -f "$WG_DIR/clients/alice.conf" ]
}

@test "ac04: add restores the backup and exits non-zero when apply fails" {
  local before
  before=$(conf_hash)
  WG_STUB_FAIL_SYNC=1 run ! "$WGPEER" add bob --pubkey "$(key B)"
  [ "$(conf_hash)" = "$before" ]
  [ ! -e "$WG_DIR/clients/bob.conf" ]
}

@test "ac10: after restoring, rollback applies the restored config again" {
  WG_STUB_FAIL_SYNC=1 run ! "$WGPEER" add bob --pubkey "$(key B)"
  [ "$(grep -c syncconf "$WG_STUB_LOG")" -eq 2 ]
  [[ "$output" == *"re-apply failed"* ]]
}

@test "ac10: a successful re-apply is reported and the file is restored" {
  local before
  before=$(conf_hash)
  WG_STUB_FAIL_SYNC=first run ! "$WGPEER" add bob --pubkey "$(key B)"
  [ "$(conf_hash)" = "$before" ]
  [[ "$output" == *"and re-applied it"* ]]
}

@test "ac10: a failed restore says to restore by hand and names the backup" {
  WG_STUB_FAIL_SYNC=1 WG_STUB_DELETE_BACKUPS="$WG_DIR" run ! "$WGPEER" add bob --pubkey "$(key B)"
  [[ "$output" == *"restore $SERVER_CONF by hand from $WG_DIR/wg0.conf.bak-"* ]]
}

@test "ac11_t01: a config file not owned by root is refused" {
  chown 65534 "$WGPEER_CONF"
  run ! "$WGPEER" list
  [[ "$output" == *"owned by root"* ]]
}

@test "ac11_t01: a group-writable config file is refused" {
  chmod 664 "$WGPEER_CONF"
  run ! "$WGPEER" list
  [[ "$output" == *"writable"* ]]
}

@test "ac11_t01: a world-writable config file is refused" {
  chmod 646 "$WGPEER_CONF"
  run ! "$WGPEER" list
  [[ "$output" == *"writable"* ]]
}

@test "ac11_t01: a symlink to a config file not owned by root is refused" {
  local target="$BATS_TEST_TMPDIR/user.conf"
  cp "$WGPEER_CONF" "$target"
  chown 65534 "$target"
  ln -sf "$target" "$WGPEER_CONF"
  run ! "$WGPEER" list
  [[ "$output" == *"owned by root"* ]]
}

@test "ac11: a symlink to a root-owned, mode 644 config file is accepted" {
  local target="$BATS_TEST_TMPDIR/real.conf"
  mv "$WGPEER_CONF" "$target"
  ln -s "$target" "$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 0 ]
}

@test "ac11: a root-owned, mode 644 config file is accepted" {
  run "$WGPEER" list
  [ "$status" -eq 0 ]
}

@test "t03: backups are owner-only even when wg0.conf is not" {
  chmod 644 "$SERVER_CONF"
  run "$WGPEER" add bob --pubkey "$(key B)" --ip 10.6.0.7
  [ "$status" -eq 0 ]
  local backup
  backup=$(find "$WG_DIR" -maxdepth 1 -name 'wg0.conf.bak-*' | head -n 1)
  [ -n "$backup" ]
  [ "$(stat -c '%a' "$backup")" = 600 ]
}

@test "t01: a config path that is not a regular file is refused without hanging" {
  rm "$WGPEER_CONF"
  mkfifo -m 644 "$WGPEER_CONF"
  run ! timeout 5 "$WGPEER" list
  [[ "$output" == *"not a regular file"* ]]
}

@test "t03: a umask set in the config file cannot loosen new key files" {
  echo "umask 022" >>"$WGPEER_CONF"
  run "$WGPEER" add carol
  [ "$status" -eq 0 ]
  [ "$(stat -c '%a' "$WG_DIR/clients/carol.conf")" = 600 ]
  [ "$(stat -c '%a' "$WG_DIR/clients")" = 700 ]
}

@test "t03: generated client config is mode 600 in a mode 700 directory" {
  run "$WGPEER" add carol
  [ "$status" -eq 0 ]
  [ "$(stat -c '%a' "$WG_DIR/clients/carol.conf")" = 600 ]
  [ "$(stat -c '%a' "$WG_DIR/clients")" = 700 ]
}
