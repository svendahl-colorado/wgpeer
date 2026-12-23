#!/usr/bin/env bats
# AC-11, AC-12 and T03: backups, applying changes to the running interface, and rollback.

setup() {
  load helpers
  setup_wg
}

@test "AC-11: add saves a backup of the old config before changing it" {
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  backups=("$SERVER_CONF".bak-*)
  [ "${#backups[@]}" -eq 1 ]
  [ "$(checksum "${backups[0]}")" = "$before" ]
}

@test "AC-11: add applies with wg syncconf, never by restarting the interface" {
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  grep -qx "wg syncconf wg0 /dev/fd/[0-9]*" "$STUB_STATE/calls"
  run grep -c "wg-quick down\|wg-quick up" "$STUB_STATE/calls"
  [ "$output" = "0" ]
  grep -q "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
}

@test "AC-12, T03: a failed apply during add restores wg0.conf and exits with an error" {
  before=$(checksum "$SERVER_CONF")
  fail_next_syncconf
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  [ -e "$STUB_STATE/synced" ]
  run grep -c "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
  [ "$output" = "0" ]
}

@test "AC-12: a failure after apply during add restores wg0.conf, re-applies it and leaves no client config" {
  before=$(checksum "$SERVER_CONF")
  touch "$STUB_STATE/fail_show"
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  [ ! -e "$WG_DIR/clients/alice.conf" ]
  run grep -c "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
  [ "$output" = "0" ]
}

@test "AC-12, T03: a failed apply during remove restores wg0.conf and re-applies it" {
  "$WGPEER" add alice
  before=$(checksum "$SERVER_CONF")
  fail_next_syncconf
  rm "$STUB_STATE/synced"
  run "$WGPEER" remove alice --yes
  [ "$status" -eq 1 ]
  [[ "$output" == *"rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  [ -e "$WG_DIR/clients/alice.conf" ]
  grep -q "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
}

@test "AC-12: when re-applying the restored config also fails, the error says to check the interface" {
  before=$(checksum "$SERVER_CONF")
  fail_next_syncconf 2
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"re-applying it also failed"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-11, T03: apply strips the server config wgpeer edited, wherever WG_DIR is" {
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  grep -qx "wg-quick strip $SERVER_CONF" "$STUB_STATE/calls"
}

@test "T03: an empty stripped config is never applied" {
  touch "$STUB_STATE/strip_empty"
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  run grep -c "wg syncconf" "$STUB_STATE/calls"
  [ "$output" = "0" ]
}

@test "AC-12, T03: rollback restores this run's backup, not the newest-named one" {
  before=$(checksum "$SERVER_CONF")
  printf 'decoy\n' >"$SERVER_CONF.bak-29991231-235959-1"
  fail_next_syncconf
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-12, AC-18: pruning never deletes this run's backup, so rollback still works" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEP_BACKUPS=1'
  before=$(checksum "$SERVER_CONF")
  printf 'decoy\n' >"$SERVER_CONF.bak-29991231-235959-1"
  fail_next_syncconf
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  [ ! -e "$SERVER_CONF.bak-29991231-235959-1" ]
}

@test "AC-12: a failure creating the clients folder rolls back add" {
  before=$(checksum "$SERVER_CONF")
  printf 'not a folder\n' >"$WG_DIR/clients"
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"creating $WG_DIR/clients failed; rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  run grep -c "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
  [ "$output" = "0" ]
}

@test "AC-12: a client config path that cannot be replaced rolls back add" {
  before=$(checksum "$SERVER_CONF")
  mkdir -p "$WG_DIR/clients/alice.conf/inside"
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"removing the old $WG_DIR/clients/alice.conf failed; rolled back: restored"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
  [ -d "$WG_DIR/clients/alice.conf/inside" ]
}
