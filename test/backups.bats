#!/usr/bin/env bats
# AC-18: only the newest KEEP_BACKUPS backups are kept.

setup() {
  load helpers
  setup_wg
}

old_backups() {
  local n
  for n in $(seq -w 1 "$1"); do
    printf 'old %s\n' "$n" >"$SERVER_CONF.bak-20260101-0000$n"
  done
}

@test "AC-18: by default add keeps the newest 10 backups and deletes the older ones" {
  old_backups 12
  run "$WGPEER" add alice
  [ "$status" -eq 0 ]
  backups=("$SERVER_CONF".bak-*)
  [ "${#backups[@]}" -eq 10 ]
  [ ! -e "$SERVER_CONF.bak-20260101-000001" ]
  [ ! -e "$SERVER_CONF.bak-20260101-000003" ]
  [ -e "$SERVER_CONF.bak-20260101-000004" ]
}

@test "AC-18: KEEP_BACKUPS sets how many backups remove keeps" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEP_BACKUPS=2'
  "$WGPEER" add alice
  old_backups 5
  run "$WGPEER" remove alice --yes
  [ "$status" -eq 0 ]
  backups=("$SERVER_CONF".bak-*)
  [ "${#backups[@]}" -eq 2 ]
  [ -e "${backups[1]}" ]
  [[ "${backups[1]}" != *bak-20260101-* ]]
}

@test "AC-18, T03: KEEP_BACKUPS must be a number from 1 to 999" {
  write_conf 'ENDPOINT="vpn.invalid:51820"' 'KEEP_BACKUPS=0'
  run "$WGPEER" list
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid KEEP_BACKUPS"* ]]
}
