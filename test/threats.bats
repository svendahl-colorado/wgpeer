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

@test "T01: remove never leaves the new server config readable by others, even briefly" {
  "$WGPEER" add alice --psk
  printf '#!/usr/bin/env bash\nfor last; do :; done\nstat -c %%a "$last" >>"$STUB_STATE/chmod_modes"\nexec /usr/bin/chmod "$@"\n' >"$BIN/chmod"
  /usr/bin/chmod 755 "$BIN/chmod"
  umask 022
  run "$WGPEER" remove alice --yes
  [ "$status" -eq 0 ]
  [ "$(cat "$STUB_STATE/chmod_modes")" = "600" ]
}
