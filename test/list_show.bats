#!/usr/bin/env bats
# AC-15, AC-16: reading peers and saved client configs.

setup() {
  load helpers
  setup_wg
  "$WGPEER" add alice
}

@test "AC-15: list shows never for a peer with no handshake" {
  run "$WGPEER" list
  [ "$status" -eq 0 ]
  [[ "${lines[0]}" == NAME* ]]
  [[ "${lines[1]}" =~ ^alice\ +$TEST_SUBNET\.2\ +never$ ]]
}

@test "AC-15: list shows the minutes since the last handshake" {
  echo "$(stub_pub 1) $(($(date +%s) - 180))" >"$STUB_STATE/handshakes"
  run "$WGPEER" list
  [ "$status" -eq 0 ]
  [[ "${lines[1]}" =~ ^alice\ +$TEST_SUBNET\.2\ +3\ min\ ago$ ]]
}

@test "AC-16: show prints the saved client config" {
  run "$WGPEER" show alice
  [ "$status" -eq 0 ]
  [ "$output" = "$(cat "$WG_DIR/clients/alice.conf")" ]
}

@test "AC-16: show is an error when there is no saved config" {
  run "$WGPEER" show bob
  [ "$status" -eq 1 ]
  [[ "$output" == *"no saved config for 'bob'"* ]]
}

@test "AC-16: qr prints the config as a QR code" {
  run "$WGPEER" qr alice
  [ "$status" -eq 0 ]
  [ "$output" = "QR-CODE" ]
}

@test "AC-16: qr is an error without qrencode" {
  rm "$BIN/qrencode"
  run "$WGPEER" qr alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"missing command: qrencode"* ]]
}
