# shellcheck shell=bash disable=SC2034 # the variables are used by the test files
# Shared setup: every test gets its own server config, settings file and stub state.
bats_require_minimum_version 1.5.0

# WGPEER_UNDER_TEST points the suite at another copy, to see a test fail on an older one.
WGPEER="${WGPEER_UNDER_TEST:-$BATS_TEST_DIRNAME/../../wgpeer}"
# Public keys in the valid 44-character form.
KEY_A="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
KEY_B="BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBA="
KEY_C="CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCA="
SERVER_PRIVATE="SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSA="

setup() {
  export STUB_STATE="$BATS_TEST_TMPDIR/state"
  export STUB_ETC="$BATS_TEST_TMPDIR/wg"
  export WGPEER_CONF="$BATS_TEST_TMPDIR/wgpeer.conf"
  export PATH="$BATS_TEST_DIRNAME/stubs:$PATH"
  CONF="$STUB_ETC/wg0.conf"
  CLIENTS="$STUB_ETC/clients"
  mkdir -p "$STUB_STATE" "$STUB_ETC"
  : >"$STUB_STATE/live"
  printf '[Interface]\nAddress = 10.6.0.1/24\nListenPort = 51820\nPrivateKey = %s\n' "$SERVER_PRIVATE" >"$CONF"
  chmod 600 "$CONF"
  printf 'WG_DIR="%s"\nENDPOINT="vpn.example.com:51820"\nDNS="10.6.0.1"\nMTU="1280"\n' "$STUB_ETC" >"$WGPEER_CONF"
  chmod 644 "$WGPEER_CONF"
}

wgpeer() { "$WGPEER" "$@"; }

# Append a hand-written peer and make it live.
given_peer() { # NAME KEY IP
  printf '\n# peer: %s\n[Peer]\nPublicKey = %s\nAllowedIPs = %s/32\n' "$1" "$2" "$3" >>"$CONF"
  echo "$2" >>"$STUB_STATE/live"
}

mode_of() { stat -c %a "$1"; }
snapshot() { cat "$CONF" "$STUB_STATE/live"; }
