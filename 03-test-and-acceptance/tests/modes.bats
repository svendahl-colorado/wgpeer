#!/usr/bin/env bats
# Files that hold keys are readable by root only (AC-07; threat T01).
load helpers

assert_private() {
  local open
  open=$(find "$STUB_ETC" -perm /077 ! -path "$STUB_ETC")
  [[ -z "$open" ]]
}

@test "D10 test_ac07_modes: an existing open client folder and file are tightened" {
  mkdir -p "$CLIENTS" && chmod 755 "$CLIENTS"
  : >"$CLIENTS/alice.conf" && chmod 644 "$CLIENTS/alice.conf"
  run -0 wgpeer add alice
  [[ "$(mode_of "$CLIENTS")" == 700 ]]
  [[ "$(mode_of "$CLIENTS/alice.conf")" == 600 ]]
}

@test "D10 test_t01_no_secret_file_readable_by_others: an open server config and backup are tightened" {
  cp "$CONF" "$CONF.bak-old"
  chmod 644 "$CONF" "$CONF.bak-old"
  run -0 wgpeer add alice
  [[ "$output" == *"could be read by others"* ]]
  assert_private
}

@test "D10 test_t01_no_secret_file_readable_by_others: remove tightens the other clients' files" {
  run -0 wgpeer add alice
  run -0 wgpeer add bob
  chmod 644 "$CLIENTS/bob.conf"
  run -0 wgpeer remove alice --yes
  assert_private
}

# Run the real tool, after noting every file under WG_DIR that others can read.
spy_on() {
  local real
  real=$(command -v "$1")
  cat >"$BATS_TEST_TMPDIR/spy/$1" <<SPY
#!/usr/bin/env bash
find "$STUB_ETC" -perm /077 ! -path "$STUB_ETC" >>"$STUB_STATE/open"
exec "$real" "\$@"
SPY
  chmod +x "$BATS_TEST_TMPDIR/spy/$1"
}

@test "D11 test_t01_no_secret_file_readable_by_others: nothing is open to others at any step" {
  given_peer alice "$KEY_A" 10.6.0.2
  mkdir "$BATS_TEST_TMPDIR/spy"
  spy_on wg
  spy_on chmod
  umask 022
  PATH="$BATS_TEST_TMPDIR/spy:$PATH" run -0 wgpeer remove alice --yes
  PATH="$BATS_TEST_TMPDIR/spy:$PATH" run -0 wgpeer add bob --psk
  [[ ! -s "$STUB_STATE/open" ]]
  assert_private
}
