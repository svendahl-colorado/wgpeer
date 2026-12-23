# Shared setup for the wgpeer bats tests. Each test gets its own WG_DIR, stub wg tools on PATH
# and a test config in $BATS_TEST_TMPDIR, so nothing touches /etc or a real interface.
# The suite must run as root (`sudo bats test/`), because wgpeer itself refuses other users.

# WGPEER is what the tests run: the script itself, or a kcov wrapper when CI measures coverage.
WGPEER_SRC="$BATS_TEST_DIRNAME/../wgpeer"
export WGPEER="$WGPEER_SRC"
if [[ -n "${WGPEER_KCOV_OUT:-}" ]]; then
  WGPEER="$BATS_TEST_DIRNAME/kcov-wgpeer"
fi
TEST_SUBNET="10.99.0"

setup_wg() {
  if [[ $EUID -ne 0 ]]; then
    echo "run the suite as root: sudo bats test/" >&2
    return 1
  fi
  export STUB_STATE="$BATS_TEST_TMPDIR/state"
  WG_DIR="$BATS_TEST_TMPDIR/etc/wireguard"
  BIN="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB_STATE" "$WG_DIR" "$BIN"
  cp "$BATS_TEST_DIRNAME"/stubs/* "$BIN"/
  chmod 755 "$BIN"/*
  export WGPEER_CONF="$BATS_TEST_TMPDIR/wgpeer.conf"
  export PATH="$BIN:/usr/sbin:/usr/bin:/sbin:/bin"
  SERVER_CONF="$WG_DIR/wg0.conf"
  write_conf 'ENDPOINT="vpn.invalid:51820"'
  write_server_conf "$TEST_SUBNET.1/24"
}

# write_conf LINE... : the wgpeer settings file, root-owned and mode 644 as installed.
write_conf() {
  {
    printf 'WG_DIR="%s"\n' "$WG_DIR"
    printf '%s\n' "$@"
  } >"$WGPEER_CONF"
  chmod 644 "$WGPEER_CONF"
}

# write_server_conf ADDRESS : a minimal wg-quick server config with no peers, mode 600.
write_server_conf() {
  printf '[Interface]\nAddress = %s\nListenPort = 51820\nPrivateKey = test-server-private-key\n' "$1" >"$SERVER_CONF"
  chmod 600 "$SERVER_CONF"
}

# fill_subnet : give every address .2 to .254 to a peer, so no address is free.
fill_subnet() {
  local n
  for n in $(seq 2 254); do
    printf '\n# peer: p%s\n[Peer]\nPublicKey = TestFillKey%032d=\nAllowedIPs = %s.%s/32\n' "$n" "$n" "$TEST_SUBNET" "$n" >>"$SERVER_CONF"
  done
}

# add_test_peers N : peers t1..tN with keys TestManyKey<n>= at addresses .2 to .N+1.
add_test_peers() {
  local n
  for n in $(seq 1 "$1"); do
    printf '\n# peer: t%s\n[Peer]\nPublicKey = TestManyKey%032d=\nAllowedIPs = %s.%s/32\n' "$n" "$n" "$TEST_SUBNET" "$((n + 1))" >>"$SERVER_CONF"
  done
}

# stub_pub N : the public key the wg stub derives from its Nth generated private key.
stub_pub() {
  printf 'TestPubKeyX%032d=' "$1"
}

fail_next_syncconf() {
  echo "${1:-1}" >"$STUB_STATE/fail_syncconf"
}

checksum() {
  sha256sum "$1" | cut -d' ' -f1
}
