#!/usr/bin/env bats
# AC-01, AC-02, AC-03, AC-17: checks wgpeer makes before it reads or changes peers.

setup() {
  load helpers
  setup_wg
}

@test "AC-01: a non-root run exits with an error and changes nothing" {
  before=$(checksum "$SERVER_CONF")
  copy=$(mktemp -d /tmp/wgpeer-ac01.XXXXXX)
  cp "$WGPEER_SRC" "$copy/wgpeer"
  chmod 755 "$copy" "$copy/wgpeer"
  run runuser -u nobody -- env PATH="$PATH" "$copy/wgpeer" list
  rm -rf "$copy"
  [ "$status" -eq 1 ]
  [[ "$output" == *"run as root"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-02: a missing wg command is an error" {
  rm "$BIN/wg"
  run command -v wg
  [ "$status" -ne 0 ]
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing command: wg"* ]]
}

@test "AC-02: a missing wg-quick command is an error" {
  rm "$BIN/wg-quick"
  run command -v wg-quick
  [ "$status" -ne 0 ]
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing command: wg-quick"* ]]
}

@test "AC-02: a missing server config is an error" {
  rm "$SERVER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"wg0.conf not found"* ]]
}

@test "AC-03: SaveConfig = true makes wgpeer refuse and say why" {
  echo "SaveConfig = true" >>"$SERVER_CONF"
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"SaveConfig=true is set"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-17: settings come from the file named in WGPEER_CONF" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEPALIVE=40'
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  grep -qx "PersistentKeepalive = 40" "$WG_DIR/clients/alice.conf"
}

@test "AC-17: without WGPEER_CONF and without /etc/wgpeer.conf the defaults apply" {
  unset WGPEER_CONF
  [ ! -e /etc/wgpeer.conf ]
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"/etc/wireguard/wg0.conf not found"* ]]
}

@test "AC-17: a WGPEER_CONF that names a missing file is an error, not the defaults" {
  export WGPEER_CONF="$BATS_TEST_TMPDIR/missing.conf"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"WGPEER_CONF names '$BATS_TEST_TMPDIR/missing.conf', which is not a readable file"* ]]
}
