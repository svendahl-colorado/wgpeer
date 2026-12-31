#!/usr/bin/env bats
# A change is made completely or not at all (AC-09, AC-19; threats T02, T03).
load helpers

assert_unchanged() { [[ "$(snapshot)" == "$before" ]]; }

@test "test_ac09_rollback D1 test_t02_failed_apply_changes_nothing: add stops when wg-quick strip fails" {
  given_peer alice "$KEY_A" 10.6.0.2
  before=$(snapshot)
  : >"$STUB_STATE/fail_strip"
  run -1 wgpeer add bob
  assert_unchanged
  [[ ! -e "$CLIENTS/bob.conf" ]]
}

@test "test_t02_failed_apply_changes_nothing D1: remove stops when wg-quick strip fails" {
  given_peer alice "$KEY_A" 10.6.0.2
  before=$(snapshot)
  : >"$STUB_STATE/fail_strip"
  run -1 wgpeer remove alice --yes
  assert_unchanged
}

@test "test_ac09_rollback D2: a failed add is not replaced by a newer hand-made copy" {
  given_peer alice "$KEY_A" 10.6.0.2
  echo "stale" >"$CONF.bak-manual"
  touch -d "+1 hour" "$CONF.bak-manual"
  before=$(snapshot)
  : >"$STUB_STATE/fail_syncconf_once"
  run -1 wgpeer add bob
  assert_unchanged
}

@test "test_ac19_remove_rollback D3 test_t03_remove_revokes_or_reports: a failed remove changes nothing" {
  given_peer alice "$KEY_A" 10.6.0.2
  before=$(snapshot)
  : >"$STUB_STATE/fail_syncconf_once"
  run -1 wgpeer remove alice --yes
  [[ "$output" != *"Removed"* ]]
  assert_unchanged
}

@test "test_t02_failed_apply_changes_nothing: when the undo fails too, the user is told" {
  : >"$STUB_STATE/fail_syncconf"
  run -1 wgpeer add bob
  [[ "$output" == *"live peers may differ"* ]]
}

@test "D8: the server key comes from the config, so it is known before anything changes" {
  run -0 wgpeer add alice
  expected=$(printf '%s\n' "$SERVER_PRIVATE" | wg pubkey)
  grep -qx "PublicKey = $expected" "$CLIENTS/alice.conf"
}

@test "D9: with another WG_DIR, the file that is edited is the file that is applied" {
  export STUB_ETC="$BATS_TEST_TMPDIR/elsewhere"
  run -0 wgpeer add alice --pubkey "$KEY_A"
  grep -qx "$KEY_A" "$STUB_STATE/live"
}

@test "test_ac09_rollback: a config without PrivateKey is refused" {
  sed -i '/PrivateKey/d' "$CONF"
  run -1 wgpeer add alice
}

@test "lost updates: a second run is refused while the first holds the lock" {
  before=$(snapshot)
  run -1 flock "$STUB_ETC" "$WGPEER" add alice
  [[ "$output" == *"another wgpeer run"* ]]
  assert_unchanged
}

@test "add leaves no staging directory behind, on success or failure" {
  run -0 wgpeer add alice
  : >"$STUB_STATE/fail_syncconf_once"
  run -1 wgpeer add bob
  run ! compgen -G "$STUB_ETC/.wgpeer.*"
}
