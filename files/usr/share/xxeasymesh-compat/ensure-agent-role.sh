#!/bin/sh
# Keep this node pinned to the XxEasyMesh agent role.
#
# Why a daemon instead of only a one-shot uci-default:
#   - uci-defaults run once on first boot. A "keep settings" sysupgrade never
#     re-runs them, so a stale role=auto / controller_headless survives the
#     flash and the node never registers as an agent again.
#   - The prebuilt xxeasymeshd rewrites role=auto into controller_headless at
#     runtime when it cannot find a controller, then never registers -> the
#     controller cannot push the WiFi template or see our IP/WiFi status.
#
# Runs as a long-lived service started by /etc/init.d/xxeasymesh-compat.
# Idempotent: writes only when the value is missing or in a known-bad state,
# and restarts xxeasymesh only when something actually changed.

LOG_TAG="xxem-role"
INTERVAL="${XXEM_ROLE_INTERVAL:-60}"
DEFAULT_CTRL="http://192.168.100.1:7890"

log() { logger -t "$LOG_TAG" "$*"; }

restart_agent() {
	local svc
	for svc in xxeasymesh xxeasymeshd; do
		if [ -x "/etc/init.d/$svc" ]; then
			"/etc/init.d/$svc" restart >/dev/null 2>&1
			return 0
		fi
	done
}

ensure_role() {
	local role url changed=0
	role=$(uci -q get xxeasymesh.main.role 2>/dev/null)
	url=$(uci -q get xxeasymesh.main.controller_url 2>/dev/null)

	# Known-bad states that must become agent. A deliberately configured
	# "controller" is left alone.
	case "$role" in
		""|auto|controller_headless)
			uci set xxeasymesh.main.role=agent
			changed=1
			;;
	esac

	# Only fill an empty controller URL; never override a manual one.
	if [ -z "$url" ]; then
		uci set xxeasymesh.main.controller_url="$DEFAULT_CTRL"
		changed=1
	fi

	if [ "$changed" -eq 1 ]; then
		uci commit xxeasymesh
		log "re-pinned role=${role:-<empty>} -> agent, url=${url:-$DEFAULT_CTRL}"
		restart_agent
	fi
}

log "started (interval=${INTERVAL}s)"
while :; do
	ensure_role
	sleep "$INTERVAL"
done
