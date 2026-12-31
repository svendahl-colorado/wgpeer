#!/usr/bin/env bats
# Acceptance criteria on the normal path (01-requirements/SPEC.md).
load helpers

@test "test_ac01_add: add puts the peer in the config, makes it live and reports it" {
  run -0 wgpeer add alice --pubkey "$KEY_A"
  [[ "$output" == *"Added 'alice' at 10.6.0.2. Client config: $CLIENTS/alice.conf"* ]]
  grep -qx "PublicKey = $KEY_A" "$CONF"
  grep -qx "$KEY_A" "$STUB_STATE/live"
}

@test "test_ac02_next_address: the lowest free address is used" {
  given_peer a "$KEY_A" 10.6.0.2
  given_peer c "$KEY_C" 10.6.0.4
  run -0 wgpeer add bob --pubkey "$KEY_B"
  [[ "$output" == *"at 10.6.0.3."* ]]
}

@test "test_ac02_next_address: a server that is not a /24 is refused" {
  sed -i 's|10.6.0.1/24|10.6.0.1/16|' "$CONF"
  before=$(snapshot)
  run -1 wgpeer add alice
  [[ "$(snapshot)" == "$before" ]]
}

@test "test_ac03_duplicates: a used name, address or key is refused" {
  given_peer alice "$KEY_A" 10.6.0.2
  before=$(snapshot)
  run -1 wgpeer add alice --pubkey "$KEY_B"
  run -1 wgpeer add bob --pubkey "$KEY_B" --ip 10.6.0.2
  run -1 wgpeer add bob --pubkey "$KEY_A"
  [[ "$(snapshot)" == "$before" ]]
}

@test "test_ac04_generated_key: a complete client config with a private key is saved" {
  run -0 wgpeer add alice
  grep -Eq '^PrivateKey = [A-Za-z0-9+/]{43}=$' "$CLIENTS/alice.conf"
  grep -qx "Address = 10.6.0.2/32" "$CLIENTS/alice.conf"
}

@test "test_ac05_own_key: with --pubkey only a placeholder is saved" {
  run -0 wgpeer add alice --pubkey "$KEY_A"
  grep -qx "PrivateKey = <PASTE CLIENT PRIVATE KEY>" "$CLIENTS/alice.conf"
}

@test "test_ac05_own_key: a malformed key is refused" {
  before=$(snapshot)
  run -1 wgpeer add alice --pubkey "not-a-key"
  [[ "$(snapshot)" == "$before" ]]
}

@test "test_ac06_psk: the preshared key is in both configs" {
  run -0 wgpeer add alice --psk
  psk=$(sed -n 's/^PresharedKey = //p' "$CONF")
  [[ -n "$psk" ]]
  grep -qx "PresharedKey = $psk" "$CLIENTS/alice.conf"
}

@test "test_ac07_modes: a new client directory and config are for root only" {
  run -0 wgpeer add alice
  [[ "$(mode_of "$CLIENTS")" == 700 ]]
  [[ "$(mode_of "$CLIENTS/alice.conf")" == 600 ]]
}

@test "test_ac08_backup: add and remove keep the previous config, with its mode" {
  cp "$CONF" "$BATS_TEST_TMPDIR/original"
  run -0 wgpeer add alice
  backup=("$CONF".bak-*)
  cmp "${backup[0]}" "$BATS_TEST_TMPDIR/original"
  [[ "$(mode_of "${backup[0]}")" == 600 ]]
}

@test "test_ac10_confirm: anything but y leaves the peer" {
  given_peer alice "$KEY_A" 10.6.0.2
  before=$(snapshot)
  run -1 wgpeer remove alice <<<"n"
  [[ "$(snapshot)" == "$before" ]]
  run -0 wgpeer remove alice <<<"y"
}

@test "test_ac11_remove: the peer leaves the config, the live list and the client folder" {
  given_peer alice "$KEY_A" 10.6.0.2
  given_peer bob "$KEY_B" 10.6.0.3
  mkdir -p "$CLIENTS" && : >"$CLIENTS/alice.conf"
  run -0 wgpeer remove alice --yes
  run ! grep -q "$KEY_A" "$CONF" "$STUB_STATE/live"
  grep -qx "$KEY_B" "$STUB_STATE/live"
  [[ ! -e "$CLIENTS/alice.conf" ]]
}

@test "test_ac12_list: name, address and handshake are shown" {
  given_peer alice "$KEY_A" 10.6.0.2
  run -0 wgpeer list
  [[ "${lines[1]}" =~ ^alice\ +10\.6\.0\.2\ +never$ ]]
}

@test "test_ac13_show_qr: the saved config is printed, or its absence reported" {
  run -0 wgpeer add alice
  run -0 wgpeer show alice
  [[ "$output" == *"Endpoint = vpn.example.com:51820"* ]]
  run -0 wgpeer qr alice
  [[ "$output" == QR:* ]]
  run -1 wgpeer show nobody
  [[ "$output" == *"no saved config for 'nobody'"* ]]
}

@test "test_ac14_preflight: not root, or SaveConfig, is refused; help still works" {
  STUB_UID=1000 run -1 wgpeer list
  echo "SaveConfig = true" >>"$CONF"
  run -1 wgpeer list
  STUB_UID=1000 run -0 wgpeer help
}

@test "test_ac15_name: a name outside the allowed characters or length is refused" {
  run -1 wgpeer add 'a b'
  run -1 wgpeer add "$(printf 'a%.0s' {1..33})"
}

@test "test_ac16_settings: the client config takes its values from the settings file" {
  run -0 wgpeer add alice
  grep -qx "DNS = 10.6.0.1" "$CLIENTS/alice.conf"
  grep -qx "MTU = 1280" "$CLIENTS/alice.conf"
  grep -qx "AllowedIPs = 0.0.0.0/0, ::/0" "$CLIENTS/alice.conf"
  grep -qx "PersistentKeepalive = 25" "$CLIENTS/alice.conf"
}

@test "test_ac16_settings: without ENDPOINT add changes nothing" {
  sed -i '/ENDPOINT/d' "$WGPEER_CONF"
  before=$(snapshot)
  run -1 wgpeer add alice
  [[ "$(snapshot)" == "$before" ]]
}

@test "test_t06_keys_only_in_show_and_qr: add, remove and list print no secret" {
  run -0 wgpeer add alice --psk
  private=$(sed -n 's/^PrivateKey = //p' "$CLIENTS/alice.conf")
  psk=$(sed -n 's/^PresharedKey = //p' "$CLIENTS/alice.conf")
  all=$output
  run -0 wgpeer list
  all+=$output
  run -0 wgpeer remove alice --yes
  all+=$output
  [[ "$all" != *"$private"* && "$all" != *"$psk"* && "$all" != *"$SERVER_PRIVATE"* ]]
}
