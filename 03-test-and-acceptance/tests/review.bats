#!/usr/bin/env bats
# Cases found in the review of the fixes (AC-08, AC-10 to AC-14, AC-18, AC-20; T02, T03, T06).
load helpers

refused() { # COMMAND...: exit 1, a wgpeer message, nothing changed
  local before
  before=$(snapshot)
  run -1 wgpeer "$@"
  [[ "$output" == *wgpeer:* ]]
  [[ "$(snapshot)" == "$before" ]]
}

# Replace a tool with one that fails when its last argument matches.
break_tool() { # TOOL PATTERN
  local real
  real=$(command -v "$1")
  mkdir -p "$BATS_TEST_TMPDIR/broken"
  cat >"$BATS_TEST_TMPDIR/broken/$1" <<BROKEN
#!/usr/bin/env bash
if [[ "\${!#}" == $2 ]]; then
  echo partial >"\${!#}"
  exit 1
fi
exec "$real" "\$@"
BROKEN
  chmod +x "$BATS_TEST_TMPDIR/broken/$1"
  PATH="$BATS_TEST_TMPDIR/broken:$PATH"
}

server_public() { printf '%s\n' "$SERVER_PRIVATE" | wg pubkey; }

@test "R1 test_ac20_ambiguous_config test_t03_remove_revokes_or_reports: a key listed twice is refused" {
  given_peer alice "$KEY_A" 10.6.0.2
  printf '\n[Peer]\nPublicKey = %s\nAllowedIPs = 192.168.5.0/24\n' "$KEY_A" >>"$CONF"
  refused remove alice --yes
  [[ "$output" == *"line "* && "$output" != *Removed* ]]
  refused add bob
}

@test "R1 test_ac20_ambiguous_config: a peer without a key is refused" {
  printf '\n# peer: alice\n[Peer]\nAllowedIPs = 10.6.0.2/32\n' >>"$CONF"
  refused add bob
  [[ "$output" == *"no PublicKey"* ]]
}

@test "R1 test_ac20_ambiguous_config: a peer with the server's own key blocks changes but can be removed" {
  given_peer bad "$(server_public)" 10.6.0.2
  given_peer alice "$KEY_A" 10.6.0.3
  refused add bob
  [[ "$output" == *"server's own"* ]]
  refused remove alice --yes
  run -0 wgpeer remove bad --yes
}

@test "R2 test_t02_failed_apply_changes_nothing: a hangup during a change does not split file and live peers" {
  : >"$STUB_STATE/hup"
  run -0 wgpeer add alice
  [[ -f "$CLIENTS/alice.conf" ]]
  grep -qxF -f "$STUB_STATE/live" <(sed -n 's/^PublicKey = //p' "$CONF")
  run -0 wgpeer remove alice --yes
  run ! grep -q "alice" "$CONF"
  [[ ! -e "$CLIENTS/alice.conf" ]]
}

@test "R3 test_t02_failed_apply_changes_nothing: a live change that did not happen is noticed" {
  given_peer alice "$KEY_A" 10.6.0.2
  : >"$STUB_STATE/ignore_syncconf"
  refused remove alice --yes
  [[ "$output" != *Removed* ]]
}

@test "R3 test_t02_failed_apply_changes_nothing: a staged config with an extra peer is not applied" {
  local real
  real=$(command -v cp)
  mkdir "$BATS_TEST_TMPDIR/broken"
  cat >"$BATS_TEST_TMPDIR/broken/cp" <<BROKEN
#!/usr/bin/env bash
"$real" "\$@"
[[ "\${!#}" != */.wgpeer.*/wg0.conf ]] || printf '\n[Peer]\nPublicKey = %s\n' "$KEY_C" >>"\${!#}"
BROKEN
  chmod +x "$BATS_TEST_TMPDIR/broken/cp"
  PATH="$BATS_TEST_TMPDIR/broken:$PATH"
  refused add alice
  [[ "$output" == *"not what was intended"* ]]
}

@test "R3: a symlinked server config stays a symlink" {
  mv "$CONF" "$STUB_ETC/real.conf"
  ln -s real.conf "$CONF"
  run -0 wgpeer add alice --pubkey "$KEY_A"
  [[ -L "$CONF" ]]
  grep -q "$KEY_A" "$STUB_ETC/real.conf"
}

@test "R3 test_ac20_ambiguous_config: a second PublicKey in one block is refused" {
  given_peer alice "$KEY_A" 10.6.0.2
  echo "PublicKey = $KEY_B" >>"$CONF"
  refused remove alice --yes
}

@test "R3 test_t04_refuses_unsafe_settings_file: a relative WG_DIR is refused" {
  echo 'WG_DIR="wg"' >>"$WGPEER_CONF"
  run -1 wgpeer list
  [[ "$output" == *"WG_DIR"* ]]
}

@test "R3: remove also waits for the lock" {
  given_peer alice "$KEY_A" 10.6.0.2
  run -1 flock "$STUB_ETC" "$WGPEER" remove alice --yes
  [[ "$output" == *"another wgpeer run"* ]]
}

@test "R3 test_ac14_preflight: a missing tool is refused" {
  mkdir "$BATS_TEST_TMPDIR/some"
  cp "$BATS_TEST_DIRNAME"/stubs/{id,wg-quick} "$BATS_TEST_TMPDIR/some"
  PATH="$BATS_TEST_TMPDIR/some:/usr/bin:/bin"
  command -v wg && skip "this system has a real wg"
  run -1 "$WGPEER" list
  [[ "$output" == *"missing command: wg"* ]]
}

@test "R3 test_ac14_preflight: a missing server config is refused" {
  rm "$CONF"
  run -1 wgpeer list
  [[ "$output" == *"not found"* ]]
}

@test "R3 test_ac12_list: the minutes since the last handshake are shown" {
  given_peer alice "$KEY_A" 10.6.0.2
  echo 1767322745 >"$STUB_STATE/handshake"
  run -0 wgpeer list
  [[ "${lines[1]}" == *"5 min ago" ]]
}

@test "R3 test_ac08_backup: remove keeps the previous config" {
  given_peer alice "$KEY_A" 10.6.0.2
  cp "$CONF" "$BATS_TEST_TMPDIR/original"
  run -0 wgpeer remove alice --yes
  backup=("$CONF".bak-*)
  cmp "${backup[0]}" "$BATS_TEST_TMPDIR/original"
}

@test "R5: a settings file that fails to load is named" {
  echo '[[ -d /nonexistent ]] && MTU=1280' >>"$WGPEER_CONF"
  run -1 wgpeer list
  [[ "$output" == *"$WGPEER_CONF failed to load"* ]]
}

@test "R6 test_t03_remove_revokes_or_reports: remove refuses extra arguments" {
  given_peer alice "$KEY_A" 10.6.0.2
  given_peer bob "$KEY_B" 10.6.0.3
  refused remove alice --yes bob
  refused remove alice --force
}

@test "R8 test_ac10_confirm: no answer is reported as aborted" {
  given_peer alice "$KEY_A" 10.6.0.2
  refused remove alice </dev/null
  [[ "$output" == *aborted* ]]
}

@test "R9 test_ac18_settings_file: a settings path that does not exist is refused" {
  WGPEER_CONF="$BATS_TEST_TMPDIR/typo.conf" run -1 wgpeer list
  [[ "$output" == *"typo.conf not found"* ]]
}

@test "R10: a client config that cannot be written says what to do" {
  break_tool mv '*/clients/*.conf'
  run -1 wgpeer add alice
  [[ "$output" == *"remove the peer and add it again"* ]]
}

@test "R11: a symlink whose target is not named like an interface works" {
  mv "$CONF" "$STUB_ETC/wireguard-home-server.conf"
  ln -s wireguard-home-server.conf "$CONF"
  run -0 wgpeer add alice
}

@test "R12 test_ac13_show_qr: a failing qrencode is not reported as a missing config" {
  run -0 wgpeer add alice
  : >"$STUB_STATE/fail_qrencode"
  run -1 wgpeer qr alice
  [[ "$output" == *"qrencode failed"* ]]
}

@test "R13 test_ac08_backup: a failed backup leaves no partial file" {
  break_tool cp '*.bak-*'
  refused add alice
  run ! compgen -G "$CONF.bak-*"
}

@test "R15 test_t05_hostile_input_refused: every server address is taken" {
  sed -i 's|10.6.0.1/24|10.6.0.1/24, 10.6.0.2/24|' "$CONF"
  echo "Address = 10.6.0.3/32" >>"$CONF"
  run -0 wgpeer add alice
  [[ "$output" == *"at 10.6.0.4."* ]]
  refused add bob --ip 10.6.0.2
}

@test "R16 test_t06_keys_only_in_show_and_qr: a key in an error from wg is hidden" {
  mkdir "$BATS_TEST_TMPDIR/loud"
  cat >"$BATS_TEST_TMPDIR/loud/wg" <<LOUD
#!/usr/bin/env bash
if [[ "\$1" == syncconf ]]; then
  echo "Key is not the correct length or format: \\\`${SERVER_PRIVATE%?}'" >&2
  exit 1
fi
exec "$BATS_TEST_DIRNAME/stubs/wg" "\$@"
LOUD
  chmod +x "$BATS_TEST_TMPDIR/loud/wg"
  PATH="$BATS_TEST_TMPDIR/loud:$PATH" run -1 wgpeer add alice
  [[ "$output" == *"not the correct length or format"*"[hidden]"* ]]
  [[ "$output" != *"${SERVER_PRIVATE:0:30}"* ]]
}
