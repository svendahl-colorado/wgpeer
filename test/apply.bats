#!/usr/bin/env bats
# AC-11, AC-12 (add path) and T03: backups and applying changes to the running interface.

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
  [[ "$output" == *"rolled back"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}
