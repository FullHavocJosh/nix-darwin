#!/usr/bin/env zsh
# The ai-dev config loader (.zsh_functions/ai/05-ai-dev-config.zsh): gateway.env and hosts.json values land in
# _AIDEV_CFG; missing files stay silent, quotes and comment lines do not leak. Fresh zsh per case, temp HOME and
# AI_DEV_CONFIG, no network. Run: zsh test_ai_dev_config.zsh
ROOT="${0:A:h:h:h:h}/.zsh_functions/ai"
T=$(mktemp -d)
mkdir -p "$T/cfg" "$T/home"
fails=0

check() { if [[ "$2" == "$3" ]]; then echo "PASS $1"; else
	echo "FAIL $1: got [$2] want [$3]"
	fails=1
fi; }
run() { # array expression, then env(1) options and assignments; sources the loader in a fresh zsh
	local expr="$1"
	shift
	env "$@" HOME="$T/home" zsh -c "source $ROOT/05-ai-dev-config.zsh; print -r -- $expr" 2>&1
}

out=$(env HOME="$T/home" AI_DEV_CONFIG="$T/missing" zsh -c "source $ROOT/05-ai-dev-config.zsh" 2>&1)
rc=$?
check "no config dir: loader prints nothing" "$out" ""
check "no config dir: source returns 0" "$rc" "0"
check "no config dir: array is empty" "$(run '${#_AIDEV_CFG}' AI_DEV_CONFIG="$T/missing")" "0"
check "default dir when AI_DEV_CONFIG is unset" "$(run '${#_AIDEV_CFG}' -u AI_DEV_CONFIG)" "0"

printf '# gateway endpoints\nGATEWAY_URL=https://llm.example/auto/v1\n\nDOPPLER_PROJECT=FullHavocJosh\nSSH_TARGET="havoc@macmini.local"\n' >"$T/cfg/gateway.env"
printf '{"macmini":"u@h"}\n' >"$T/cfg/hosts.json"
check "gateway.env value loads" "$(run '${_AIDEV_CFG[GATEWAY_URL]}' AI_DEV_CONFIG="$T/cfg")" "https://llm.example/auto/v1"
check "value after the blank line loads" "$(run '${_AIDEV_CFG[DOPPLER_PROJECT]}' AI_DEV_CONFIG="$T/cfg")" "FullHavocJosh"
check "double-quoted value loses the quotes" "$(run '${_AIDEV_CFG[SSH_TARGET]}' AI_DEV_CONFIG="$T/cfg")" "havoc@macmini.local"
check "hosts.json entry loads as host_NAME" "$(run '${_AIDEV_CFG[host_macmini]}' AI_DEV_CONFIG="$T/cfg")" "u@h"
check "comment and blank lines add no keys" "$(run '${#_AIDEV_CFG}' AI_DEV_CONFIG="$T/cfg")" "4"
check "missing key falls back to the literal" "$(run '${_AIDEV_CFG[NOPE]:-fallback}' AI_DEV_CONFIG="$T/cfg")" "fallback"

# The gateway file reads _AIDEV_CFG with the old literals as fallback: GATEWAY_URL picks the review base,
# DOPPLER_PROJECT and DOPPLER_CONFIG pick the key lookup. Stub curl and doppler; fresh zsh per case.
mkdir "$T/bin" "$T/gw"
printf '#!/bin/sh\ncat >/dev/null\necho "$STUB_TIERS"\n' >"$T/bin/curl"
printf '#!/bin/sh\necho "$*" >>"$DOPPLER_LOG"\nexit 1\n' >"$T/bin/doppler"
chmod +x "$T/bin/"*
printf 'GATEWAY_URL=https://gw.example/auto/v1\nDOPPLER_PROJECT=P1\nDOPPLER_CONFIG=C1\n' >"$T/gw/gateway.env"
POOL='{"groups":{"pool":[{"id":"josh-g14","device":"Josh G14","model":"qwen3-coder-30b","healthy":true}]}}'
base() { # AI_DEV_CONFIG value; prints _llm_gateway_review_base
	env -u AISTACK_GATEWAY_URL -u AISTACK_REVIEW_GATEWAY PATH="$T/bin:$PATH" HOME="$T/home" AI_DEV_CONFIG="$1" \
		AISTACK_GATEWAY_KEY=k STUB_TIERS="$POOL" zsh -c "source $ROOT/05-ai-dev-config.zsh; source $ROOT/25-llm-gateway.zsh; _llm_gateway_review_base" 2>&1
}
check "review base uses the config GATEWAY_URL" "$(base "$T/gw")" "https://gw.example/auto/v1"
check "review base keeps the literal without config" "$(base "$T/missing")" "https://llm.rollet.family/auto/v1"
dopargs() { # AI_DEV_CONFIG value; prints the doppler stub's arguments
	: >"$T/doppler.log"
	env -u AISTACK_GATEWAY_KEY -u LLM_DEVICE PATH="$T/bin:$PATH" HOME="$T/home" DOPPLER_LOG="$T/doppler.log" \
		AI_DEV_CONFIG="$1" zsh -c "source $ROOT/05-ai-dev-config.zsh; source $ROOT/25-llm-gateway.zsh; _llm_gateway_key" >/dev/null 2>&1
	cat "$T/doppler.log"
}
check "doppler project and config come from the config" "$(dopargs "$T/gw")" "secrets get LLM_PUBLIC_API_KEY --project P1 --config C1 --plain"
check "doppler keeps the literals without config" "$(dopargs "$T/missing")" "secrets get LLM_PUBLIC_API_KEY --project FullHavocJosh --config root_hetzner-cluster --plain"
rm -f "$T/bin/curl" "$T/bin/doppler" "$T/gw/gateway.env" "$T/doppler.log"
rmdir "$T/bin" "$T/gw" 2>/dev/null

# _aistack_tier0 (30-run-ai.zsh) takes DOPPLER_PROJECT/TAMER_CONFIG/DOPPLER_CONFIG and the two tamer URLs from
# _AIDEV_CFG, literals as fallback. It redefines _aistack_tamer_ok inside itself, so stubbing that function would
# be clobbered; doppler and curl stubs on PATH instead: doppler logs its args and echoes a key (so the public
# tier runs), curl logs the URL it gets and answers 000, every tier fails and _aistack_tier0 walks to local.
mkdir "$T/bin" "$T/t4"
printf '%s\n' '#!/bin/sh
echo "$*" >>"$DOPPLER_LOG"
echo k' >"$T/bin/doppler"
printf '%s\n' '#!/bin/sh
for u; do :; done
echo "${u%%/models}" >>"$CURL_LOG"
echo 000' >"$T/bin/curl"
chmod +x "$T/bin/"*
printf 'DOPPLER_PROJECT=P1\nTAMER_CONFIG=C2\nDOPPLER_CONFIG=C3\nTAMER_MINI_URL=http://m.example:1/v1\nLUMO_PUBLIC_URL=https://l.example/v1\n' >"$T/t4/gateway.env"
tier0() { # AI_DEV_CONFIG value; prints _aistack_tier0 output, then the doppler args and tamer URLs it used
	: >"$T/doppler.log"; : >"$T/tamer.log"
	env PATH="$T/bin:$PATH" HOME="$T/home" AI_DEV_CONFIG="$1" DOPPLER_LOG="$T/doppler.log" CURL_LOG="$T/tamer.log" \
		zsh -c "unset -m 'AISTACK_*'; source $ROOT/05-ai-dev-config.zsh; source $ROOT/30-run-ai.zsh; _aistack_tier0" 2>&1
	cat "$T/doppler.log" "$T/tamer.log"
}
check "tier0 reads doppler args and tamer urls from the config" "$(tier0 "$T/t4")" "local
secrets get LUMO_TAMER_API_KEY --project P1 --config C2 --plain
secrets get LUMO_PUBLIC_API_KEY --project P1 --config C3 --plain
http://127.0.0.1:3003/v1
http://m.example:1/v1
https://l.example/v1"
check "tier0 keeps the literals without config" "$(tier0 "$T/missing")" "local
secrets get LUMO_TAMER_API_KEY --project FullHavocJosh --config root_macmini --plain
secrets get LUMO_PUBLIC_API_KEY --project FullHavocJosh --config root_hetzner-cluster --plain
http://127.0.0.1:3003/v1
http://macminim1.rollet.family:3003/v1
https://lumo.rollet.family/v1"
rm -f "$T/bin/curl" "$T/bin/doppler" "$T/t4/gateway.env" "$T/doppler.log" "$T/tamer.log"
rmdir "$T/bin" "$T/t4" 2>/dev/null

rm -f "$T/cfg/gateway.env" "$T/cfg/hosts.json"
rmdir "$T/cfg" "$T/home" "$T" 2>/dev/null

# Hosts config tests: with a hosts config {"macmini":"u@m.example","macbookpro":"u@b.example"} in the temp config dir
# and a hostname stub on PATH printing MacBookM2Pro, sourcing the 05 loader then the peer file and calling _tuios_peer
# prints 'macmini u@m.example'; with the stub printing MacMiniM1 it prints 'macbookpro u@b.example'; with no config
# it prints the old literals.
mkdir -p "$T/cfg" "$T/bin"
printf 'DOPPLER_PROJECT=P1
' >"$T/cfg/gateway.env"
printf '{"macmini":"u@m.example","macbookpro":"u@b.example"}
' >"$T/cfg/hosts.json"
printf '#!/bin/sh\necho MacBookM2Pro\n' >"$T/bin/hostname"
chmod +x "$T/bin/hostname"
out_macmini=$(env -u HOSTNAME HOME="$T/home" AI_DEV_CONFIG="$T/cfg" PATH="$T/bin:$PATH" zsh -c "source $ROOT/../ai/05-ai-dev-config.zsh; source $ROOT/../tuios/40-peer.zsh; _tuios_peer" 2>&1)
check "peer with macmini host config" "$out_macmini" "macmini u@m.example"
printf '#!/bin/sh\necho MacMiniM1\n' >"$T/bin/hostname"
out_macbookpro=$(env -u HOSTNAME HOME="$T/home" AI_DEV_CONFIG="$T/cfg" PATH="$T/bin:$PATH" zsh -c "source $ROOT/../ai/05-ai-dev-config.zsh; source $ROOT/../tuios/40-peer.zsh; _tuios_peer" 2>&1)
check "peer with macbookpro host config" "$out_macbookpro" "macbookpro u@b.example"
rm -f "$T/cfg/gateway.env" "$T/cfg/hosts.json"
rmdir "$T/cfg" "$T/home" "$T/bin" 2>/dev/null

# Sourcing the peer file alone, with hostname stub MacBookM2Pro, prints the old literal.
mkdir -p "$T/home"
printf '#!/bin/sh\necho MacBookM2Pro\n' >"$T/bin/hostname"
chmod +x "$T/bin/hostname"
out=$(env -u HOSTNAME HOME="$T/home" PATH="$T/bin:$PATH" zsh -c "source $ROOT/../tuios/40-peer.zsh; _tuios_peer" 2>&1)
check "peer alone prints old literal" "$out" "macmini havoc@macminim1.rollet.family"

exit $fails
