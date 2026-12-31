#!/usr/bin/env bats
# The settings file is shell code run as root, so only root may be able to write it
# (AC-18; threat T04).
load helpers

add_marker() { echo ": >'$BATS_TEST_TMPDIR/ran'" >>"$WGPEER_CONF"; }

@test "D18 test_ac18_settings_file test_t04_refuses_unsafe_settings_file: writable by others" {
  add_marker
  for mode in 666 664 646; do
    chmod "$mode" "$WGPEER_CONF"
    run -1 wgpeer list
    [[ "$output" == *"refusing to run it"* ]]
  done
  [[ ! -e "$BATS_TEST_TMPDIR/ran" ]]
}

@test "test_ac18_settings_file test_t04_refuses_unsafe_settings_file: owned by someone else" {
  [[ ! -O /etc/passwd ]] || skip "the tests are running as root"
  WGPEER_CONF=/etc/passwd run -1 wgpeer list
  [[ "$output" == *"must be owned by root"* ]]
}

@test "D18 test_t04_refuses_unsafe_settings_file: help never runs the file" {
  add_marker
  run -0 wgpeer help
  [[ ! -e "$BATS_TEST_TMPDIR/ran" ]]
}

@test "test_ac18_settings_file: a safe file is used" {
  add_marker
  run -0 wgpeer list
  [[ -e "$BATS_TEST_TMPDIR/ran" ]]
}

@test "test_t04_refuses_unsafe_settings_file: an interface name that is not one is refused" {
  echo 'WG_IF="../wg0"' >>"$WGPEER_CONF"
  run -1 wgpeer list
  [[ "$output" == *"WG_IF"* ]]
}
