#!/usr/bin/env bats
# AC-14: removing a peer.

setup() {
  load helpers
  setup_wg
  "$WGPEER" add alice
  "$WGPEER" add bob
}

@test "AC-14: remove --yes drops only that peer's block, applies and deletes its client config" {
  chmod 640 "$SERVER_CONF"
  run "$WGPEER" remove alice --yes
  [ "$status" -eq 0 ]
  run grep -c "peer: alice" "$SERVER_CONF"
  [ "$output" = "0" ]
  grep -q "peer: bob" "$SERVER_CONF"
  grep -q "AllowedIPs = $TEST_SUBNET.3/32" "$SERVER_CONF"
  [ "$(stat -c '%a' "$SERVER_CONF")" = "640" ]
  [ ! -e "$WG_DIR/clients/alice.conf" ]
  [ -e "$WG_DIR/clients/bob.conf" ]
  run grep -c "AllowedIPs = $TEST_SUBNET.2/32" "$STUB_STATE/synced"
  [ "$output" = "0" ]
}

@test "AC-14: remove asks first and stops when the answer is not yes" {
  before=$(checksum "$SERVER_CONF")
  run bash -c 'echo n | "$0" remove alice' "$WGPEER"
  [ "$status" -eq 1 ]
  [[ "$output" == *"aborted"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-14: remove refuses a peer that does not exist" {
  run "$WGPEER" remove carol --yes
  [ "$status" -eq 1 ]
  [[ "$output" == *"no peer named 'carol'"* ]]
}
