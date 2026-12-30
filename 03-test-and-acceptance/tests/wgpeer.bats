#!/usr/bin/env bats
# Acceptance tests for wgpeer: one test (or more) per AC in 01-requirements/SPEC.md (02-04).
# Run as root: wsl -d Ubuntu -u root -- bats -r 03-test-and-acceptance/tests

load helpers

@test "AC-01: add NAME generates keys, takes the next free address and applies live" {
	run_wgpeer add bob
	[ "$status" -eq 0 ]
	[[ "$output" == *"Added 'bob' at 10.6.0.3."* ]]
	grep -Eq '^# peer: bob \(added [0-9]{4}-[0-9]{2}-[0-9]{2}\)$' "$STUB_WG_DIR/wg0.conf"
	grep -qx "PublicKey = $CLIENT_PUB" "$STUB_WG_DIR/wg0.conf"
	grep -qx 'AllowedIPs = 10.6.0.3/32' "$STUB_WG_DIR/wg0.conf"
	grep -q '^syncconf wg0 ' "$STUB_LOG"
	grep -qx "PrivateKey = $CLIENT_PRIV" "$STUB_WG_DIR/clients/bob.conf"
	grep -qx 'Address = 10.6.0.3/32' "$STUB_WG_DIR/clients/bob.conf"
	grep -qx "PublicKey = $SERVER_PUB" "$STUB_WG_DIR/clients/bob.conf"
	[ "$(stat -c '%a' "$STUB_WG_DIR/clients/bob.conf")" = 600 ]
}

@test "AC-02: add --pubkey uses the given key and stores no private key" {
	run_wgpeer add pc --pubkey "$OTHER_PUB"
	[ "$status" -eq 0 ]
	grep -qx "PublicKey = $OTHER_PUB" "$STUB_WG_DIR/wg0.conf"
	grep -qx 'PrivateKey = <PASTE CLIENT PRIVATE KEY>' "$STUB_WG_DIR/clients/pc.conf"
	[[ "$output" == *"No private key stored"* ]]
}

@test "AC-03: add refuses a malformed public key" {
	run_wgpeer add pc --pubkey not-a-key
	[ "$status" -eq 1 ]
	[[ "$output" == *"invalid public key"* ]]
}

@test "AC-04: add refuses a duplicate name" {
	run_wgpeer add alice
	[ "$status" -eq 1 ]
	[[ "$output" == *"peer 'alice' already exists"* ]]
}

@test "AC-04: add refuses an address already in use" {
	run_wgpeer add bob --ip 10.6.0.2
	[ "$status" -eq 1 ]
	[[ "$output" == *"10.6.0.2 already in use"* ]]
}

@test "AC-04: add refuses a public key already in use" {
	run_wgpeer add bob --pubkey "$ALICE_PUB"
	[ "$status" -eq 1 ]
	[[ "$output" == *"public key already in use"* ]]
}

@test "AC-05: add --ip uses the given address" {
	run_wgpeer add bob --ip 10.6.0.50
	[ "$status" -eq 0 ]
	grep -qx 'AllowedIPs = 10.6.0.50/32' "$STUB_WG_DIR/wg0.conf"
}

@test "AC-06: add --psk writes the preshared key into the server and client blocks" {
	run_wgpeer add bob --psk
	[ "$status" -eq 0 ]
	grep -qx "PresharedKey = $PSK" "$STUB_WG_DIR/wg0.conf"
	grep -qx "PresharedKey = $PSK" "$STUB_WG_DIR/clients/bob.conf"
}

@test "AC-07: add backs up the server config first, keeping its mode" {
	run_wgpeer add bob
	[ "$status" -eq 0 ]
	backup=$(compgen -G "$STUB_WG_DIR/wg0.conf.bak-*")
	[[ "$backup" =~ wg0\.conf\.bak-[0-9]{8}-[0-9]{6}$ ]]
	[ "$(stat -c '%a' "$backup")" = 600 ]
	[ "$(grep -c 'peer: bob' "$backup")" = 0 ]
}

@test "AC-08: a failed apply during add restores the backup and exits with an error" {
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	STUB_SYNC_FAIL=1 run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"rolled back"* ]]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
}

@test "AC-09: remove --yes removes the block, applies and deletes the client config" {
	run_wgpeer add bob
	run_wgpeer remove bob --yes
	[ "$status" -eq 0 ]
	[[ "$output" == *"Removed 'bob'."* ]]
	[ "$(grep -c 'peer: bob' "$STUB_WG_DIR/wg0.conf")" = 0 ]
	grep -q 'peer: alice' "$STUB_WG_DIR/wg0.conf"
	[ ! -e "$STUB_WG_DIR/clients/bob.conf" ]
}

@test "AC-09: remove asks first and stops on no" {
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc/wgpeer.conf" bash -c "echo n | bash '$WGPEER_SRC' remove alice"
	[ "$status" -eq 1 ]
	[[ "$output" == *"aborted"* ]]
	grep -q 'peer: alice' "$STUB_WG_DIR/wg0.conf"
}

@test "AC-09: a failed apply during remove restores the backup and exits with an error" {
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	STUB_SYNC_FAIL=1 run_wgpeer remove alice --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"rolled back"* ]]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
	[ "$(stat -c '%a' "$STUB_WG_DIR/wg0.conf")" = 600 ]
}

@test "AC-10: list shows name, address and last handshake" {
	echo "$ALICE_PUB $(($(date +%s) - 150))" >"$STUB_HANDSHAKES"
	run_wgpeer list
	[ "$status" -eq 0 ]
	[[ "${lines[0]}" =~ ^NAME\ +IP\ +HANDSHAKE$ ]]
	[[ "${lines[1]}" =~ ^alice\ +10\.6\.0\.2\ +2\ min\ ago$ ]]
}

@test "AC-10: list shows never for a peer with no handshake" {
	run_wgpeer list
	[ "$status" -eq 0 ]
	[[ "${lines[1]}" =~ ^alice\ +10\.6\.0\.2\ +never$ ]]
}

@test "AC-11: show prints the saved client config" {
	run_wgpeer add bob
	run_wgpeer show bob
	[ "$status" -eq 0 ]
	[[ "$output" == *"Address = 10.6.0.3/32"* ]]
}

@test "AC-11: qr pipes the saved client config to qrencode" {
	run_wgpeer add bob
	run_wgpeer qr bob
	[ "$status" -eq 0 ]
	[[ "${lines[0]}" == "QR(-t ansiutf8)" ]]
	[[ "$output" == *"Address = 10.6.0.3/32"* ]]
}

@test "AC-12: a peer command refuses to run when not root" {
	nr=$(mktemp -d /tmp/wgpeer-nonroot.XXXXXX)
	chmod 755 "$nr"
	cp "$WGPEER_SRC" "$nr/wgpeer"
	chmod 755 "$nr/wgpeer"
	run runuser -u nobody -- env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc/none.conf" bash "$nr/wgpeer" list
	rm -r "$nr"
	[ "$status" -eq 1 ]
	[[ "$output" == *"run as root (sudo)"* ]]
}

@test "AC-12: a peer command refuses to run when wg is missing" {
	rm "$T/bin/wg"
	run env PATH="$T/bin:/usr/bin:/bin" WGPEER_CONF="$T/etc/wgpeer.conf" bash "$WGPEER_SRC" list
	[ "$status" -eq 1 ]
	[[ "$output" == *"missing command: wg"* ]]
}

@test "AC-12: a peer command refuses to run when the server config is missing" {
	rm "$STUB_WG_DIR/wg0.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"wg0.conf not found"* ]]
}

@test "AC-12: a peer command refuses to run when SaveConfig = true" {
	sed -i 's/^ListenPort.*/&\nSaveConfig = true/' "$STUB_WG_DIR/wg0.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"SaveConfig=true is set"* ]]
}

@test "AC-13: add refuses a name with characters outside A-Za-z0-9._-" {
	run_wgpeer add 'bad name'
	[ "$status" -eq 1 ]
	[[ "$output" == *"name must match"* ]]
}

@test "AC-13: add refuses a name longer than 32 characters" {
	run_wgpeer add "$(printf 'a%.0s' {1..33})"
	[ "$status" -eq 1 ]
	[[ "$output" == *"name must match"* ]]
}

@test "AC-14: add refuses a server address that is not a /24" {
	sed -i 's|^Address = .*|Address = 10.6.0.1/16|' "$STUB_WG_DIR/wg0.conf"
	run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"only /24 server addresses supported"* ]]
}

@test "AC-14: add refuses when no address is free" {
	fill_subnet
	run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"no free address in 10.6.0.0/24"* ]]
}

@test "AC-14: add refuses when ENDPOINT is not set" {
	write_settings
	run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"ENDPOINT not set"* ]]
}

@test "AC-15: settings come from WGPEER_CONF, with the documented defaults" {
	run_wgpeer add bob
	[ "$status" -eq 0 ]
	grep -qx 'Endpoint = vpn.test:51820' "$STUB_WG_DIR/clients/bob.conf"
	grep -qx 'AllowedIPs = 0.0.0.0/0, ::/0' "$STUB_WG_DIR/clients/bob.conf"
	grep -qx 'PersistentKeepalive = 25' "$STUB_WG_DIR/clients/bob.conf"
	[ "$(grep -c '^DNS' "$STUB_WG_DIR/clients/bob.conf")" = 0 ]
}

@test "AC-15: without WGPEER_CONF the settings file is /etc/wgpeer.conf" {
	grep -qx 'CONF_FILE="${WGPEER_CONF:-/etc/wgpeer.conf}"' "$WGPEER_SRC"
}

@test "T01: refuses a settings file writable by group or others" {
	chmod 666 "$T/etc/wgpeer.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"wgpeer.conf must not be writable by group or others"* ]]
}

@test "T01: refuses a settings file in a folder writable by others" {
	chmod 777 "$T/etc"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"/etc must not be writable by group or others"* ]]
}

@test "T01: refuses a settings file not owned by root" {
	chown nobody "$T/etc/wgpeer.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"wgpeer.conf must be owned by root"* ]]
}

@test "T01: refuses a settings file given as a relative path" {
	cd "$T"
	run env PATH="$T/bin:$PATH" WGPEER_CONF=etc/wgpeer.conf bash "$WGPEER_SRC" list
	[ "$status" -eq 1 ]
	[[ "$output" == *"settings file must be an absolute path: etc/wgpeer.conf"* ]]
}

@test "T01: refuses a settings file that is a symbolic link" {
	mv "$T/etc/wgpeer.conf" "$T/etc/real.conf"
	ln -s "$T/etc/real.conf" "$T/etc/wgpeer.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"settings file must not be a symbolic link"* ]]
}

@test "T01: the settings file is not sourced when it is refused" {
	write_settings 'touch "$STUB_WG_DIR/ran"'
	chmod 666 "$T/etc/wgpeer.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[ ! -e "$STUB_WG_DIR/ran" ]
}

@test "AC-16: refuses an interface name outside wg-quick's pattern" {
	write_settings "WG_IF=\"wg0'; touch $T/x; '\""
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"WG_IF must match"* ]]
	[ ! -e "$T/x" ]
}

@test "AC-16: refuses a relative WG_DIR" {
	echo 'WG_DIR=wireguard' >"$T/etc/wgpeer.conf"
	run_wgpeer list
	[ "$status" -eq 1 ]
	[[ "$output" == *"WG_DIR must be an absolute path"* ]]
}

@test "T03: add refuses an --ip with a newline in it" {
	run_wgpeer add bob --ip $'10.6.0.5\nAllowedIPs = 0.0.0.0/0'
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must be an address in 10.6.0.0/24"* ]]
	[ "$(grep -c 'peer: bob' "$STUB_WG_DIR/wg0.conf")" = 0 ]
}

@test "T03: add refuses an --ip that adds a second route" {
	run_wgpeer add bob --ip '10.6.0.5/32, 0.0.0.0/0'
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must be an address in 10.6.0.0/24"* ]]
}

@test "T03: add refuses an --ip outside the server's /24" {
	run_wgpeer add bob --ip 10.7.0.5
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must be an address in 10.6.0.0/24"* ]]
}

@test "T03: add refuses an --ip with a leading zero" {
	run_wgpeer add bob --ip 10.6.0.010
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must be an address in 10.6.0.0/24"* ]]
}

@test "T03: add refuses the broadcast address .255" {
	run_wgpeer add bob --ip 10.6.0.255
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must end in 2 to 254"* ]]
}

@test "AC-17: add refuses the server's own address" {
	sed -i 's|^Address = .*|Address = 10.6.0.9/24|' "$STUB_WG_DIR/wg0.conf"
	run_wgpeer add bob --ip 10.6.0.9
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip is the server's own address"* ]]
}

@test "AC-17: add refuses .1" {
	run_wgpeer add bob --ip 10.6.0.1
	[ "$status" -eq 1 ]
	[[ "$output" == *"--ip must end in 2 to 254"* ]]
}

@test "T01: refuses a settings file when a folder higher up is writable by others" {
	mkdir -p "$T/up/etc"
	chmod 777 "$T/up"
	chmod 755 "$T/up/etc"
	cp -p "$T/etc/wgpeer.conf" "$T/up/etc/wgpeer.conf"
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/up/etc/wgpeer.conf" bash "$WGPEER_SRC" list
	[ "$status" -eq 1 ]
	[[ "$output" == *"/up must not be writable by group or others"* ]]
}

@test "T01: allows a root-owned sticky folder higher up, such as /tmp" {
	mkdir -p "$T/sticky/etc"
	chmod 1777 "$T/sticky"
	chmod 755 "$T/sticky/etc"
	cp -p "$T/etc/wgpeer.conf" "$T/sticky/etc/wgpeer.conf"
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/sticky/etc/wgpeer.conf" bash "$WGPEER_SRC" list
	[ "$status" -eq 0 ]
}

@test "T01: sources the resolved path, not a path through a symbolic link" {
	ln -s "$T/etc" "$T/etc-link"
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc-link/wgpeer.conf" bash "$WGPEER_SRC" list
	[ "$status" -eq 0 ]
	[[ "${lines[1]}" =~ ^alice ]]
}

@test "T02: remove writes files with umask 077, whatever the caller's umask" {
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc/wgpeer.conf" bash -c "umask 022; bash '$WGPEER_SRC' remove alice --yes"
	[ "$status" -eq 0 ]
	grep -qx 'syncconf wg0 umask=0077' "$STUB_LOG"
	[ "$(stat -c '%a' "$STUB_WG_DIR/wg0.conf")" = 600 ]
}

@test "T02: add writes the client config and its folder owner-only" {
	run env PATH="$T/bin:$PATH" WGPEER_CONF="$T/etc/wgpeer.conf" bash -c "umask 022; bash '$WGPEER_SRC' add bob"
	[ "$status" -eq 0 ]
	[ "$(stat -c '%a' "$STUB_WG_DIR/clients")" = 700 ]
	[ "$(stat -c '%a' "$STUB_WG_DIR/clients/bob.conf")" = 600 ]
}

@test "AC-08: a failed apply restores the backup made by this run, not an older one" {
	touch -d '2026-01-01' "$STUB_WG_DIR/wg0.conf.bak-20260101-000000"
	echo stale >"$STUB_WG_DIR/wg0.conf.bak-20991231-235959"
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	STUB_SYNC_FAIL=1 run_wgpeer add bob
	[ "$status" -eq 1 ]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
}

@test "T04: a failed wg-quick strip during add rolls back and applies nothing" {
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	STUB_STRIP_FAIL=1 run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"rolled back"* ]]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
	[ "$(grep -c syncconf "$STUB_LOG")" = 0 ]
	[ ! -e "$STUB_WG_DIR/clients/bob.conf" ]
}

@test "T04: a failed wg-quick strip during remove rolls back and applies nothing" {
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	STUB_STRIP_FAIL=1 run_wgpeer remove alice --yes
	[ "$status" -eq 1 ]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
	[ "$(grep -c syncconf "$STUB_LOG")" = 0 ]
}

@test "T04: empty wg-quick strip output is a failed apply, not an empty config" {
	STUB_STRIP_EMPTY=1 run_wgpeer add bob
	[ "$status" -eq 1 ]
	[ "$(grep -c syncconf "$STUB_LOG")" = 0 ]
}

@test "T04: add applies the config in WG_DIR, with bob and without Address" {
	run_wgpeer add bob
	[ "$status" -eq 0 ]
	grep -qx "PublicKey = $CLIENT_PUB" "$STUB_WG_DIR/applied"
	grep -qx "PublicKey = $ALICE_PUB" "$STUB_WG_DIR/applied"
	[ "$(grep -c '^Address' "$STUB_WG_DIR/applied")" = 0 ]
}

@test "AC-09: remove applies a config without the removed peer" {
	run_wgpeer remove alice --yes
	[ "$status" -eq 0 ]
	[ "$(grep -c "$ALICE_PUB" "$STUB_WG_DIR/applied")" = 0 ]
	grep -qx 'PrivateKey = TESTONLY' "$STUB_WG_DIR/applied"
}

@test "AC-09: removing a peer keeps the whole block of the peer after it" {
	run_wgpeer add bob
	run_wgpeer remove alice --yes
	[ "$status" -eq 0 ]
	[ "$(grep -c 'peer: alice' "$STUB_WG_DIR/wg0.conf")" = 0 ]
	grep -q '^# peer: bob ' "$STUB_WG_DIR/wg0.conf"
	grep -qx "PublicKey = $CLIENT_PUB" "$STUB_WG_DIR/wg0.conf"
	grep -qx 'AllowedIPs = 10.6.0.3/32' "$STUB_WG_DIR/wg0.conf"
}

@test "AC-09: remove matches the name exactly, so a.b doesn't match axb" {
	run_wgpeer add axb
	run_wgpeer remove a.b --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"no peer named 'a.b'"* ]]
	grep -q '^# peer: axb ' "$STUB_WG_DIR/wg0.conf"
}

@test "AC-03: add refuses a public key with a second line in it" {
	run_wgpeer add pc --pubkey "$OTHER_PUB"$'\nAllowedIPs = 0.0.0.0/0'
	[ "$status" -eq 1 ]
	[[ "$output" == *"invalid public key"* ]]
	[ "$(grep -c '0.0.0.0/0' "$STUB_WG_DIR/wg0.conf")" = 0 ]
}

@test "AC-07: add stops before changing the config when the backup fails" {
	cp "$STUB_WG_DIR/wg0.conf" "$T/before"
	fail_cp
	run_wgpeer add bob
	[ "$status" -eq 1 ]
	[[ "$output" == *"backup failed"* ]]
	cmp "$T/before" "$STUB_WG_DIR/wg0.conf"
}
