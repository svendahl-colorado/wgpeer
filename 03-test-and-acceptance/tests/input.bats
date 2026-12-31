#!/usr/bin/env bats
# Bad input is refused before anything changes (AC-15, AC-17; threat T05).
load helpers

refused() {
  local before
  before=$(snapshot)
  run -1 wgpeer "$@"
  [[ "$output" == wgpeer:* ]]
  [[ "$(snapshot)" == "$before" && ! -e "$CLIENTS" ]]
}

@test "D15 test_ac05_own_key: an empty --pubkey is refused, not replaced by a new key" {
  refused add alice --pubkey ""
}

@test "D16 test_ac17_ip_check test_t05_hostile_input_refused: the server's own address" {
  refused add alice --ip 10.6.0.1
}

@test "D16 test_ac17_ip_check: an address outside the /24" {
  refused add alice --ip 10.7.0.5
}

@test "D16 test_ac17_ip_check: the network and broadcast addresses" {
  refused add alice --ip 10.6.0.0
  refused add alice --ip 10.6.0.255
}

@test "D16 test_ac17_ip_check: malformed addresses" {
  refused add alice --ip nonsense
  refused add alice --ip 10.6.0.05
  refused add alice --ip 10.6.0.5/32
  refused add alice --ip $'10.6.0.5\n10.6.0.6'
}

@test "test_ac17_ip_check: .1 and .254 are usable when they are free" {
  sed -i 's|10.6.0.1/24|10.6.0.9/24|' "$CONF"
  run -0 wgpeer add alice --ip 10.6.0.1
  run -0 wgpeer add bob --ip 10.6.0.254
}

@test "D17: a missing option value is reported" {
  refused add alice --pubkey
  refused add alice --ip
}

@test "D19 test_t05_hostile_input_refused: the server's own public key is refused" {
  refused add alice --pubkey "$(printf '%s\n' "$SERVER_PRIVATE" | wg pubkey)"
}

@test "test_ac05_own_key: a key that wg would reject is refused" {
  refused add alice --pubkey "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB="
}

@test "D6 test_ac15_name: add refuses a name that starts with -" {
  refused add -x
  refused add --psk
}
