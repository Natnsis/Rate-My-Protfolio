#!/bin/bash
# Installs a devfolio-api binary that CI streams in on stdin, then restarts
# the service and rolls back if it doesn't come up healthy.
#
# This is the ONLY thing the CI key can run: its line in
# /home/devfolio-deploy/.ssh/authorized_keys is
#   restrict,command="/usr/local/bin/devfolio-api-receive" ssh-ed25519 AAAA... github-actions-devfolio-api
# so a leaked key can't open a shell, forward ports or read anything. CI calls
#   ssh devfolio-deploy@host "deploy <git sha> <sha256 of the binary>" < server
#
# Installed by setup-server.sh, root-owned so the deploy user can't edit it.
# devfolio-deploy owns /opt/devfolio-api and may only run, via sudo,
#   systemctl restart devfolio-api   and   journalctl -u devfolio-api ...
set -euo pipefail

APP=/opt/devfolio-api
BIN=$APP/server
HEALTH=http://127.0.0.1:8096/healthz
MAX_BYTES=$((200 * 1024 * 1024))

fail() { echo "deploy: $*" >&2; exit 1; }

# shellcheck disable=SC2086
set -- ${SSH_ORIGINAL_COMMAND:-}
[ "${1:-}" = deploy ] || fail 'usage: deploy <git-sha> <sha256>'
sha=${2:-} sum=${3:-}
[[ $sha =~ ^[0-9a-f]{7,40}$ ]] || fail 'bad git sha'
[[ $sum =~ ^[0-9a-f]{64}$ ]] || fail 'bad sha256'

exec 9>"$APP/.deploy.lock"
flock -w 120 9 || fail 'another deploy is running'

tmp=$(mktemp "$APP/.incoming.XXXXXX")
trap 'rm -f "$tmp"' EXIT
head -c $((MAX_BYTES + 1)) >"$tmp"
size=$(stat -c %s "$tmp")
[ "$size" -gt 0 ] && [ "$size" -le "$MAX_BYTES" ] || fail "binary size $size out of range"
[ "$(sha256sum "$tmp" | cut -d' ' -f1)" = "$sum" ] || fail 'checksum mismatch, upload was damaged'
[ "$(head -c 4 "$tmp" | od -An -tx1 | tr -d ' \n')" = 7f454c46 ] || fail 'not a Linux binary'
chmod 755 "$tmp"

healthy() {
	for _ in $(seq 30); do
		curl -fsS -m 2 "$HEALTH" >/dev/null 2>&1 && return 0
		sleep 1
	done
	return 1
}

# First deploy: nothing to roll back to.
[ -f "$BIN" ] && cp -p "$BIN" "$BIN.prev"
mv -f "$tmp" "$BIN"
sudo -n /usr/bin/systemctl restart devfolio-api 9>&-
if healthy; then
	echo "$sha $(date -u +%FT%TZ)" >>"$APP/DEPLOYS"
	echo "deploy: $sha is live"
	exit 0
fi

echo "deploy: $sha did not pass /healthz, rolling back" >&2
sudo -n /usr/bin/journalctl -u devfolio-api -n 30 --no-pager 9>&- 2>&1 | tail -30 >&2 || true
[ -f "$BIN.prev" ] || fail 'first deploy failed and there is nothing to roll back to'
mv -f "$BIN.prev" "$BIN"
sudo -n /usr/bin/systemctl restart devfolio-api 9>&-
healthy && fail 'rolled back to the previous binary' || fail 'rollback ALSO unhealthy, check the server'
