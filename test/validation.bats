#!/usr/bin/env bats
# T02 (code run as root from the settings file) and T03 (a bad edit takes the VPN down):
# the settings file and every value from it or the command line are checked before use (04-30).

setup() {
  load helpers
  setup_wg
}

@test "AC-17, T02: a settings file not owned by root is refused before it is read" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' "touch '$BATS_TEST_TMPDIR/ran'"
  chown nobody "$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"must be owned by root"* ]]
  [ ! -e "$BATS_TEST_TMPDIR/ran" ]
}

@test "AC-17, T02: a settings file that others can write is refused before it is read" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' "touch '$BATS_TEST_TMPDIR/ran'"
  chmod 666 "$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"must be owned by root"* ]]
  [ ! -e "$BATS_TEST_TMPDIR/ran" ]
}

@test "T02: an interface name with shell characters is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' "WG_IF='wg0; touch $BATS_TEST_TMPDIR/ran'"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid WG_IF"* ]]
  [ ! -e "$BATS_TEST_TMPDIR/ran" ]
}

@test "T02: a relative WG_DIR is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"'
  printf 'WG_DIR="etc/../wireguard"\n' >>"$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid WG_DIR"* ]]
}

@test "T03: an ENDPOINT without a port is refused" {
  write_conf 'ENDPOINT="vpn.invalid"'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid ENDPOINT"* ]]
}

@test "T03: a DNS value with a line break is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' $'DNS="10.99.0.1\nPostUp = id"'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid DNS"* ]]
}

@test "T03: an out-of-range MTU is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'MTU=70000'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid MTU"* ]]
}

@test "T03: a KEEPALIVE that is not a number is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEPALIVE="25s"'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid KEEPALIVE"* ]]
}

@test "T03: CLIENT_ALLOWED_IPS with other characters is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'CLIENT_ALLOWED_IPS="0.0.0.0/0; id"'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid CLIENT_ALLOWED_IPS"* ]]
}

@test "T03: add refuses a malformed --ip and changes nothing" {
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice --ip "$TEST_SUBNET.2;id"
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid --ip"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "T03: add refuses an --ip outside the server's /24" {
  run "$WGPEER" add alice --ip "10.98.0.5"
  [ "$status" -eq 1 ]
  [[ "$output" == *"--ip must be in $TEST_SUBNET.2 to $TEST_SUBNET.254"* ]]
}

@test "T03: add refuses the broadcast address as --ip" {
  run "$WGPEER" add alice --ip "$TEST_SUBNET.255"
  [ "$status" -eq 1 ]
  [[ "$output" == *"--ip must be in"* ]]
}

@test "T03: add refuses the server's own address as --ip" {
  write_server_conf "$TEST_SUBNET.10/24"
  run "$WGPEER" add alice --ip "$TEST_SUBNET.10"
  [ "$status" -eq 1 ]
  [[ "$output" == *"--ip must be in"* ]]
}

@test "T03: add refuses an option with no value" {
  run "$WGPEER" add alice --ip
  [ "$status" -eq 1 ]
  [[ "$output" == *"--ip needs a value"* ]]
}

@test "T03: add accepts a valid --ip" {
  run "$WGPEER" add alice --ip "$TEST_SUBNET.9"
  [ "$status" -eq 0 ]
  grep -qx "AllowedIPs = $TEST_SUBNET.9/32" "$SERVER_CONF"
}

@test "T02: apply passes the interface name as an argument, not through a shell string" {
  run grep -c 'bash -c' "$WGPEER_SRC"
  [ "$output" = "0" ]
}

@test "T03: add refuses an --ip with a leading zero" {
  run "$WGPEER" add alice --ip "$TEST_SUBNET.08"
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid --ip"* ]]
}

@test "AC-17, T02: a relative WGPEER_CONF path is refused" {
  cd "$BATS_TEST_TMPDIR"
  export WGPEER_CONF="wgpeer.conf"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"must be an absolute path"* ]]
}

@test "AC-17, T02: a settings file that its group can write is refused before it is read" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' "touch '$BATS_TEST_TMPDIR/ran'"
  chmod 664 "$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"must be owned by root"* ]]
  [ ! -e "$BATS_TEST_TMPDIR/ran" ]
}

@test "T02: a WG_DIR with /../ in it is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"'
  printf 'WG_DIR="/etc/../tmp"\n' >>"$WGPEER_CONF"
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid WG_DIR"* ]]
}

@test "T03: an MTU below 576 is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'MTU=500'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid MTU"* ]]
}

@test "T03: a KEEPALIVE above 65535 is refused" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEPALIVE=65536'
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid KEEPALIVE"* ]]
}

@test "T03: add refuses --pubkey with no value" {
  run "$WGPEER" add alice --pubkey
  [ "$status" -eq 1 ]
  [[ "$output" == *"--pubkey needs a value"* ]]
}

@test "T03: a CLIENT_ALLOWED_IPS longer than 512 characters is refused" {
  long=$(printf '1%.0s' $(seq 513))
  write_conf 'ENDPOINT="vpn.invalid:51820"' "CLIENT_ALLOWED_IPS=\"$long\""
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid CLIENT_ALLOWED_IPS"* ]]
}
