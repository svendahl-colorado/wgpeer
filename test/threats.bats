#!/usr/bin/env bats
# T01 (key disclosure). T03 is tested in apply.bats; T02 comes with the settings-file check.

setup() {
  load helpers
  setup_wg
}

@test "T01: no file wgpeer writes under WG_DIR is readable by group or others" {
  umask 022
  run "$WGPEER" add alice --psk
  [ "$status" -eq 0 ]
  run find "$WG_DIR" -type f -perm /077
  [ "$output" = "" ]
}
