#!/usr/bin/env bats
# Peers are read and matched exactly (AC-03, AC-11, AC-12, AC-20; threats T03, T05).
load helpers

@test "D4 test_ac11_remove: a name comment inside a block removes that peer only" {
  printf '\n[Peer]\n# peer: alice\nPublicKey = %s\nAllowedIPs = 10.6.0.2/32\n' "$KEY_A" >>"$CONF"
  echo "$KEY_A" >>"$STUB_STATE/live"
  given_peer bob "$KEY_B" 10.6.0.3
  run -0 wgpeer remove alice --yes
  run ! grep -q "$KEY_A" "$CONF"
  grep -q "$KEY_B" "$CONF"
}

@test "D4: a name comment inside the last block removes that peer" {
  printf '\n[Peer]\nPublicKey = %s\n# peer: alice\nAllowedIPs = 10.6.0.2/32\n' "$KEY_A" >>"$CONF"
  echo "$KEY_A" >>"$STUB_STATE/live"
  run -0 wgpeer remove alice --yes
  run ! grep -q "$KEY_A" "$CONF" "$STUB_STATE/live"
}

@test "D5 test_t05_hostile_input_refused: a name is not a pattern" {
  given_peer axb "$KEY_A" 10.6.0.2
  before=$(snapshot)
  run -1 wgpeer remove a.b --yes
  [[ "$(snapshot)" == "$before" ]]
  run -0 wgpeer add a.b
}

@test "D6: a peer whose name starts with - can be removed" {
  given_peer -x "$KEY_A" 10.6.0.2
  run -0 wgpeer remove -x --yes
  run ! grep -q "$KEY_A" "$CONF"
}

@test "D7 test_ac03_duplicates: a duplicate is found early in a long list" {
  for i in $(seq 2 253); do
    printf '\n# peer: peer-with-a-rather-long-name-%03d\n[Peer]\nPublicKey = %041dA%s=\nAllowedIPs = 10.6.0.%d/32\n' "$i" "$i" A "$i"
  done >>"$CONF"
  sed -n 's/^PublicKey = //p' "$CONF" >"$STUB_STATE/live"
  before=$(snapshot)
  for _ in 1 2 3 4 5; do
    run -1 wgpeer add peer-with-a-rather-long-name-002
    [[ "$output" == *"already exists"* ]]
  done
  [[ "$(snapshot)" == "$before" ]]
}

@test "D12 test_ac08_backup: two changes in the same second keep both backups" {
  run -0 wgpeer add alice
  run -0 wgpeer add bob
  backups=("$CONF".bak-*)
  [[ ${#backups[@]} -eq 2 ]]
}

@test "D13 test_ac12_list: one row per peer, with or without addresses" {
  printf '\n# peer: two\n[Peer]\nPublicKey = %s\nAllowedIPs = 10.6.0.2/32\nAllowedIPs = 192.168.1.0/24\n' "$KEY_A" >>"$CONF"
  printf '\n# peer: none\n[Peer]\nPublicKey = %s\n' "$KEY_B" >>"$CONF"
  run -0 wgpeer list
  [[ ${#lines[@]} -eq 3 ]]
  [[ "${lines[2]}" =~ ^none\ +-\  ]]
}

@test "D13: a failed wg show is reported, not shown as never" {
  given_peer alice "$KEY_A" 10.6.0.2
  : >"$STUB_STATE/fail_show"
  run -0 wgpeer list
  [[ "$output" == *"unknown"* && "$output" != *"never"* ]]
}

@test "D14 test_ac03_duplicates: AllowedIPs before PublicKey, in any case, is still seen" {
  printf '\n# peer: alice\n[peer]\nallowedips=10.6.0.2/32\npublickey=%s # laptop\n' "$KEY_A" >>"$CONF"
  run -1 wgpeer add bob --ip 10.6.0.2
  run -1 wgpeer add bob --pubkey "$KEY_A"
  run -0 wgpeer add bob
  [[ "$output" == *"at 10.6.0.3."* ]]
}

@test "test_ac02_next_address: an address inside another peer's range is used" {
  printf '\n# peer: range\n[Peer]\nPublicKey = %s\nAllowedIPs = 10.6.0.0/29\n' "$KEY_A" >>"$CONF"
  run -0 wgpeer add bob
  [[ "$output" == *"at 10.6.0.8."* ]]
}

@test "test_ac20_ambiguous_config: a name followed by a blank line is refused with its line" {
  printf '\n# peer: alice\n\n[Peer]\nPublicKey = %s\nAllowedIPs = 10.6.0.2/32\n' "$KEY_A" >>"$CONF"
  before=$(snapshot)
  for command in "remove alice --yes" "add bob" list; do
    # shellcheck disable=SC2086
    run -1 wgpeer $command
    [[ "$output" == *"line 6"* ]]
  done
  [[ "$(snapshot)" == "$before" ]]
}

@test "test_ac20_ambiguous_config: two names on one peer are refused" {
  printf '\n# peer: alice\n[Peer]\n# peer: bob\nPublicKey = %s\nAllowedIPs = 10.6.0.2/32\n' "$KEY_A" >>"$CONF"
  run -1 wgpeer remove alice --yes
}

@test "test_t03_remove_revokes_or_reports: a name used by two peers is not guessed" {
  given_peer alice "$KEY_A" 10.6.0.2
  given_peer alice "$KEY_B" 10.6.0.3
  before=$(snapshot)
  run -1 wgpeer remove alice --yes
  [[ "$(snapshot)" == "$before" ]]
}
