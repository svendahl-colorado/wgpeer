# Shared setup for the wgpeer bats tests (svendahl 03-71, 04-03).
#
# The tests run as root, because wgpeer refuses anything else: in CI with sudo, on houndy with
# `wsl -d Ubuntu -u root -- bats -r 03-test-and-acceptance/tests`. Each test gets its own
# temporary WireGuard folder and settings file, and stub `wg`, `wg-quick` and `qrencode` commands
# first on PATH, so no test touches a real interface or /etc.

WGPEER_SRC="$BATS_TEST_DIRNAME/../../wgpeer"

# Fixed keys: 43 base64 characters and "=", like real WireGuard keys, but obviously fake.
CLIENT_PRIV="C$(printf '%042d' 1)="
CLIENT_PUB="P$(printf '%042d' 2)="
SERVER_PUB="S$(printf '%042d' 3)="
PSK="K$(printf '%042d' 4)="
ALICE_PUB="A$(printf '%042d' 5)="
# shellcheck disable=SC2034 # used by wgpeer.bats
OTHER_PUB="O$(printf '%042d' 6)="

setup_file() {
	if [[ $EUID -ne 0 ]]; then
		echo "run the wgpeer tests as root (sudo, or wsl -u root)" >&2
		return 1
	fi
	if [[ -x /usr/bin/wg || -x /usr/sbin/wg || -x /usr/local/bin/wg ]]; then
		echo "a real wg is installed here; run the tests on a machine without wireguard-tools" >&2
		return 1
	fi
}

setup() {
	T="$BATS_TEST_TMPDIR"
	export STUB_WG_DIR="$T/wireguard"
	export STUB_LOG="$T/stub.log"
	export STUB_HANDSHAKES="$T/handshakes"
	export CLIENT_PRIV CLIENT_PUB SERVER_PUB PSK
	mkdir -p "$T/bin" "$T/etc" "$STUB_WG_DIR"
	chmod 755 "$T/etc"
	chmod 700 "$STUB_WG_DIR"
	write_stubs
	write_server_conf
	write_settings 'ENDPOINT="vpn.test:51820"'
	: >"$STUB_LOG"
	: >"$STUB_HANDSHAKES"
}

write_stubs() {
	cat >"$T/bin/wg" <<'STUB'
#!/usr/bin/env bash
case "$1" in
genkey) echo "$CLIENT_PRIV" ;;
pubkey) cat >/dev/null && echo "$CLIENT_PUB" ;;
genpsk) echo "$PSK" ;;
show) [[ "$3" == public-key ]] && echo "$SERVER_PUB" || cat "$STUB_HANDSHAKES" ;;
syncconf)
	echo "syncconf $2 umask=$(umask)" >>"$STUB_LOG"
	cat "$3" >"$STUB_WG_DIR/applied"
	[[ -z "${STUB_SYNC_FAIL:-}" ]]
	;;
*) exit 2 ;;
esac
STUB
	cat >"$T/bin/wg-quick" <<'STUB'
#!/usr/bin/env bash
# Like wg-quick, strip needs an existing file; STUB_STRIP_FAIL and STUB_STRIP_EMPTY fake a failure.
[[ "$1" == strip && -f "$2" ]] || exit 1
[[ -z "${STUB_STRIP_FAIL:-}" ]] || exit 1
[[ -z "${STUB_STRIP_EMPTY:-}" ]] || exit 0
grep -v '^Address' "$2"
STUB
	cat >"$T/bin/qrencode" <<'STUB'
#!/usr/bin/env bash
echo "QR($*)"
cat
STUB
	chmod 755 "$T/bin/wg" "$T/bin/wg-quick" "$T/bin/qrencode"
}

# A server with one named peer, alice, at 10.6.0.2.
write_server_conf() {
	cat >"$STUB_WG_DIR/wg0.conf" <<CONF
[Interface]
Address = 10.6.0.1/24
ListenPort = 51820
PrivateKey = TESTONLY

# peer: alice (added 2026-01-01)
[Peer]
PublicKey = $ALICE_PUB
AllowedIPs = 10.6.0.2/32
CONF
	chmod 600 "$STUB_WG_DIR/wg0.conf"
}

# Writes the settings file with WG_DIR pointing at the test folder, plus any extra lines.
write_settings() {
	{
		echo "WG_DIR=\"$STUB_WG_DIR\""
		printf '%s\n' "$@"
	} >"$T/etc/wgpeer.conf"
	chmod 644 "$T/etc/wgpeer.conf"
}

# Fills 10.6.0.3 to 10.6.0.254, so the /24 has no free address left.
fill_subnet() {
	local n
	for n in $(seq 3 254); do
		printf '\n# peer: p%s\n[Peer]\nPublicKey = X%042d=\nAllowedIPs = 10.6.0.%s/32\n' "$n" "$n" "$n"
	done >>"$STUB_WG_DIR/wg0.conf"
}

# Puts a cp first on PATH that fails, to fake a full or read-only disk (root ignores modes).
fail_cp() {
	printf '#!/usr/bin/env bash\nexit 1\n' >"$T/bin/cp"
	chmod 755 "$T/bin/cp"
}

run_wgpeer() {
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc/wgpeer.conf" bash "$WGPEER_SRC" "$@"
}
