#!/bin/sh
# Coder workspace work for the Rex coder plugin, run on this Mac:
#   workspace.sh setup|up|stop WORKSPACE APP_CLIENT_ID
# setup and up start the workspace and its Rex server, then connect Rex.app to it.
# setup also opens Add Remote Host when Rex.app doesn't have the workspace yet.
set -eu

mode=$1 ws=$2 app=${3:-}

# Run in the background, keep a log to read when something goes wrong.
if [ ! -t 1 ]; then
	log="${TMPDIR:-/tmp}/rex-coder.log"
	exec >>"$log" 2>&1
	printf '\n== %s %s %s\n' "$(date)" "$mode" "$ws"
fi

say() { printf '%s\n' "$*"; }

notify() {
	osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv)' \
		-e 'end run' "Coder: $ws" "$1" >/dev/null 2>&1 || true
}

# In a pane, keep a failure on screen until it's read.
die() {
	say "$*" >&2
	notify "$*"
	if [ -t 0 ]; then
		printf 'Press enter to close.'
		read -r _ || true
	fi
	exit 1
}

status() {
	coder list --search "name:$ws" -o json 2>/dev/null |
		jq -r --arg n "$ws" '.[] | select(.name == $n) | .latest_build.status'
}

start_workspace() {
	i=0
	while [ "$i" -lt 180 ]; do
		s=$(status)
		case "$s" in
		running) return ;;
		"") die "There's no Coder workspace named $ws." ;;
		stopped | failed | canceled)
			say "Starting ${ws}…"
			coder start "$ws" --yes || die "coder start $ws failed."
			;;
		deleting | deleted) die "$ws is $s." ;;
		*)
			say "$ws is $s, waiting…"
			sleep 5
			;;
		esac
		i=$((i + 1))
	done
	die "$ws didn't start in time."
}

# Rex.app needs ssh://USER@HOST, so take the address Rex already knows, or ask the workspace for its user.
endpoint() {
	ep=$(rex hosts list --json 2>/dev/null | jq -r --arg h "@$ws.coder" \
		'[.hosts[].host.endpoints[] | select(startswith("ssh://") and endswith($h))][0] // empty')
	if [ -z "$ep" ]; then
		user=$(ssh -o BatchMode=yes "$ws.coder" whoami) || die "Can't ssh to $ws.coder. Run coder config-ssh, then try again."
		ep="ssh://$user@$ws.coder"
	fi
}

# The workspace has no systemd, so its Rex server must be started after each workspace start.
start_rex_server() {
	rex -S "$ep" --timeout 30s whoami >/dev/null 2>&1 && return
	say "Starting the Rex server on ${ws}…"
	rc=0
	ssh -o BatchMode=yes "$ws.coder" \
		'PATH=$HOME/.local/bin:$PATH; command -v rex >/dev/null || exit 3; rex server start' || rc=$?
	if [ "$rc" -eq 3 ]; then
		say "Rex isn't on $ws yet. Installing it…"
		rex server install "$ep" || die "Couldn't install Rex on $ws."
	elif [ "$rc" -ne 0 ]; then
		die "Couldn't start the Rex server on $ws."
	fi
	rex -S "$ep" --timeout 30s whoami >/dev/null || die "The Rex server on $ws doesn't answer."
}

app_on_workspace() {
	rex -S "$ep" --timeout 30s client ls --json 2>/dev/null |
		jq -e '.clients[] | select(.info.kind == "app" and .connection_state == "connected")' >/dev/null
}

wait_for_app() {
	i=0
	while [ "$i" -lt "$1" ]; do
		app_on_workspace && return 0
		sleep 1
		i=$((i + 1))
	done
	return 1
}

# Rex.app's saved hosts show up in `rex hosts` under the app's names, so try each one with this address.
# Connect Host only works on a host that was disconnected. After a workspace restart, Rex.app is still
# retrying on its own schedule, so disconnect it first to reconnect now.
reconnect_app() {
	app_on_workspace && return 0
	[ -n "$app" ] || return 1
	labels=$(rex hosts list --json 2>/dev/null |
		jq -r --arg ep "$ep" '.hosts[].host | select(.endpoints | index($ep)) | .label')
	for label in $labels; do
		rex -C "$app" do client.host.connect host="$label" >/dev/null 2>&1 ||
			{ rex -C "$app" do client.host.disconnect host="$label" >/dev/null 2>&1 &&
				rex -C "$app" do client.host.connect host="$label" >/dev/null 2>&1; } ||
			continue
		say "Connecting Rex.app to ${ws}…"
		wait_for_app 30 && return 0
	done
	return 1
}

add_to_app() {
	[ -n "$app" ] || die "Rex.app isn't connected, so it can't add $ws."
	printf '%s' "$ep" | pbcopy
	rex -C "$app" do client.host.add >/dev/null || die "Rex.app didn't open Add Remote Host."
	say "In Add Remote Host, paste $ep (it's on your clipboard) and choose Add."
	notify "Paste $ep into Add Remote Host and choose Add."
	wait_for_app 300 || die "Rex.app hasn't connected to $ws. Run Coder: Start Workspace once it's added."
}

case "$mode" in
setup | up)
	start_workspace
	endpoint
	start_rex_server
	if reconnect_app; then
		say "Rex.app is connected to $ws."
	elif [ "$mode" = setup ]; then
		add_to_app
		say "Rex.app is connected to $ws."
	else
		die "$ws is running, but Rex.app doesn't have it. Run Coder: Set Up Workspace."
	fi
	notify "Ready in Rex."
	;;
stop)
	say "Stopping ${ws}…"
	coder stop "$ws" --yes || die "coder stop $ws failed."
	notify "Stopped."
	;;
*) die "Unknown mode $mode." ;;
esac
