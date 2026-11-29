#!/bin/bash
# jb-m2-pro puller post_cmd: install deps, restart the server's LaunchAgent, then wait until /health reports
# this checkout's sha (an old process still holding the port would answer too). Does nothing when /health
# already reports it. The jobs need no restart: each run starts fresh from the checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
label=com.jasonbenn.jarvis-rss
sha="$(git rev-parse HEAD)"
live_sha() { curl -fsS --max-time 2 http://127.0.0.1:3001/health 2>/dev/null | sed -n 's/.*"sha": *"\([0-9a-f]*\)".*/\1/p'; }

[ "$(live_sha)" = "$sha" ] && { echo "health already reports ${sha:0:7}"; exit 0; }
"$HOME/.bun/bin/bun" install --frozen-lockfile
for l in $label $label-paywall $label-filter; do
  cmp -s "deploy/$l.plist" "$HOME/Library/LaunchAgents/$l.plist" \
    || echo "warning: deploy/$l.plist differs from the installed one; reinstall it (deploy/README-m2.md)" >&2
done
launchctl kickstart -k "gui/$(id -u)/$label"
for _ in $(seq 30); do [ "$(live_sha)" = "$sha" ] && { echo "health: ${sha:0:7}"; exit 0; }; sleep 2; done
echo "/health did not report ${sha:0:7} within 60 s; see ~/Library/Logs/jarvis-rss.log" >&2; exit 1
