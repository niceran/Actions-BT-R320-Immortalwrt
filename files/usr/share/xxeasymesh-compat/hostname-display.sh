#!/bin/sh
# Push this node's real hostname to the XxEasyMesh controller as the vendor
# display name, so the UI shows e.g. "Lwrt" instead of the hardcoded
# "XxEasyMesh OpenWrt Native Node" (vendor_id "xx_openwrt").
#
# The prebuilt xxeasymeshd binary reports a fixed vendor display name and
# never sends the system hostname, and the embedded web JS cannot be edited.
# The controller resolves vendor_id -> display_name from its vendor profile
# table, exposed via /api/xxeasymesh/v1/vendors/save. We register a JSON
# profile matching this node's AL MAC OUI with display_name = real hostname.
# All caps fields are copied verbatim from the native xx_openwrt profile so
# mesh behaviour is unchanged; only the label differs.
#
# Runs on the agent node; safe to run repeatedly (idempotent).

BASE=/usr/share/xxeasymesh-compat
TPL="$BASE/hostname-display.json.tpl"
API_BASE="http://127.0.0.1:7890/api/xxeasymesh/v1"
INTERVAL=120

al_mac_oui() {
	# Preferred: local agent status exposes local_al_mac. Take only the first
	# match (head -1) because controller_al_mac also contains a MAC.
	local al
	al=$(curl -sf --max-time 4 "$API_BASE/agent/status" 2>/dev/null | \
		grep -oE '"local_al_mac":"[0-9a-fA-F:]+"' | head -1 | \
		grep -oE '[0-9a-fA-F]{2}(:[0-9a-fA-F]{2}){2}' | head -1)
	[ -n "$al" ] && { echo "$al"; return 0; }
	# Fallback: bridge MAC.
	cat /sys/class/net/br-lan/address 2>/dev/null | \
		grep -oE '[0-9a-fA-F]{2}(:[0-9a-fA-F]{2}){2}' | head -1
}

controller_url() {
	local u
	u=$(uci -q get xxeasymesh.main.controller_url 2>/dev/null)
	u=${u%/}   # strip trailing slash to avoid double-slash in API path
	case "$u" in
		http*7890*|https*7890*) echo "$u" ;;
		*) echo "http://192.168.100.1:7890" ;;
	esac
}

push_once() {
	[ -f "$TPL" ] || return 1
	local hn oui ctrl body resp
	hn=$(cat /proc/sys/kernel/hostname 2>/dev/null)
	[ -z "$hn" ] && hn=$(uci -q get system.@system[0].hostname 2>/dev/null)
	[ -z "$hn" ] && return 1
	oui=$(al_mac_oui)
	[ -z "$oui" ] && return 1
	ctrl=$(controller_url)

	body=$(sed -e "s|__HOSTNAME__|$hn|" -e "s|__OUI__|$oui|" "$TPL")
	resp=$(curl -sf --max-time 5 -X POST -H 'Content-Type: application/json' \
		--data-binary "$body" "$ctrl/api/xxeasymesh/v1/vendors/save" 2>/dev/null)
	case "$resp" in
		*'"saved"'*) curl -sf --max-time 5 -X POST \
			"$ctrl/api/xxeasymesh/v1/vendors/reload" >/dev/null 2>&1 ;;
	esac
}

# One-shot mode (used by init hot-start and manual runs).
if [ "$1" = "once" ]; then
	push_once
	exit $?
fi

# Daemon mode: push at boot then periodically re-assert (survives controller
# restart wiping runtime vendor overrides).
logger -t xxeasymesh-hostname "hostname display daemon started"
while :; do
	push_once
	sleep "$INTERVAL"
done
