#!/usr/bin/env bats
# AC-04 to AC-10, AC-13: adding a peer.

setup() {
  load helpers
  setup_wg
}

@test "AC-04: add refuses a name with characters outside the allowlist" {
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add 'bad name;id'
  [ "$status" -eq 1 ]
  [[ "$output" == *"name must match"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-04: add refuses a name longer than 32 characters" {
  run "$WGPEER" add aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
  [ "$status" -eq 1 ]
  [[ "$output" == *"name must match"* ]]
}

@test "AC-04: remove, show and qr refuse a bad name" {
  run "$WGPEER" remove '../x' --yes
  [ "$status" -eq 1 ]
  [[ "$output" == *"name must match"* ]]
  run "$WGPEER" show '../x'
  [ "$status" -eq 1 ]
  [[ "$output" == *"name must match"* ]]
  run "$WGPEER" qr '../x'
  [ "$status" -eq 1 ]
  [[ "$output" == *"name must match"* ]]
}

@test "AC-05: add refuses when ENDPOINT is not set and changes nothing" {
  write_conf
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"ENDPOINT not set"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-06: add refuses a name that already exists" {
  "$WGPEER" add alice
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"already exists"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-06: add refuses an address that is already in use" {
  "$WGPEER" add alice
  run "$WGPEER" add bob --ip "$TEST_SUBNET.2"
  [ "$status" -eq 1 ]
  [[ "$output" == *"already in use"* ]]
}

@test "AC-06: add refuses a public key that is already in use" {
  "$WGPEER" add alice --pubkey "$(stub_pub 7)"
  run "$WGPEER" add bob --pubkey "$(stub_pub 7)"
  [ "$status" -eq 1 ]
  [[ "$output" == *"public key already in use"* ]]
}

@test "AC-07: add gives the lowest free addresses after the server's own" {
  "$WGPEER" add alice
  "$WGPEER" add bob
  grep -q "AllowedIPs = $TEST_SUBNET.2/32" "$SERVER_CONF"
  grep -q "AllowedIPs = $TEST_SUBNET.3/32" "$SERVER_CONF"
}

@test "AC-07: add refuses a server address that is not a /24" {
  write_server_conf "$TEST_SUBNET.1/16"
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"only /24 server addresses"* ]]
}

@test "AC-07: add refuses when no address is free" {
  fill_subnet
  run "$WGPEER" add alice
  [ "$status" -eq 1 ]
  [[ "$output" == *"no free address"* ]]
}

@test "AC-08: without --pubkey the client config holds the generated private key" {
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  grep -qx "PrivateKey = TestPrivKey$(printf '%032d' 1)=" "$WG_DIR/clients/alice.conf"
  grep -qx "PublicKey = $(stub_pub 1)" "$SERVER_CONF"
}

@test "AC-08: with --pubkey the client config holds a placeholder" {
  run "$WGPEER" add alice --pubkey "$(stub_pub 5)"
  [ "$status" -eq 0 ]
  grep -qx "PrivateKey = <PASTE CLIENT PRIVATE KEY>" "$WG_DIR/clients/alice.conf"
}

@test "AC-09: add refuses a malformed public key and changes nothing" {
  before=$(checksum "$SERVER_CONF")
  run "$WGPEER" add alice --pubkey "not-a-key"
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid public key"* ]]
  [ "$(checksum "$SERVER_CONF")" = "$before" ]
}

@test "AC-10: --psk writes the same preshared key to server and client configs" {
  run "$WGPEER" add alice --psk
  [ "$status" -eq 0 ]
  psk="PresharedKey = TestPresharedKey$(printf '%027d' 1)="
  grep -qx "$psk" "$SERVER_CONF"
  grep -qx "$psk" "$WG_DIR/clients/alice.conf"
}

@test "AC-13: the client config is root-only and has every field" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'DNS="10.99.0.1"' 'MTU=1280'
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  out="$WG_DIR/clients/alice.conf"
  [ "$(stat -c '%a %U' "$out")" = "600 root" ]
  grep -qx "Address = $TEST_SUBNET.2/32" "$out"
  grep -qx "DNS = 10.99.0.1" "$out"
  grep -qx "MTU = 1280" "$out"
  grep -qx "PublicKey = TestServerPub$(printf '%030d' 0)=" "$out"
  grep -qx "Endpoint = vpn.invalid:51820" "$out"
  grep -qx "AllowedIPs = 0.0.0.0/0, ::/0" "$out"
  grep -qx "PersistentKeepalive = 25" "$out"
}

@test "AC-06: add refuses a duplicate public key in a config with 200 peers" {
  add_test_peers 200
  run "$WGPEER" add bob --pubkey "TestManyKey$(printf '%032d' 1)="
  [ "$status" -eq 1 ]
  [[ "$output" == *"public key already in use"* ]]
}

@test "AC-06: add refuses a duplicate name in a config with 200 peers" {
  add_test_peers 200
  run "$WGPEER" add t1
  [ "$status" -eq 1 ]
  [[ "$output" == *"peer 't1' already exists"* ]]
}

@test "AC-06: add refuses a duplicate --ip in a config with 200 peers" {
  add_test_peers 200
  run "$WGPEER" add bob --ip "$TEST_SUBNET.2"
  [ "$status" -eq 1 ]
  [[ "$output" == *"$TEST_SUBNET.2 already in use"* ]]
}

@test "AC-06: names are compared exactly, not as patterns" {
  "$WGPEER" add axb
  run "$WGPEER" remove a.b --yes
  [ "$status" -eq 1 ]
  [[ "$output" == *"no peer named 'a.b'"* ]]
}
