# jarvis-rss on jb-m2-pro

The feed server runs as a user LaunchAgent from `/Users/jasonbenn/code/jarvis-rss`, on `127.0.0.1:3001` only; `tailscale serve` makes it `https://jb-m2-pro.tail908832.ts.net:8450` on the tailnet, and nose's nginx proxies rss.jasonbenn.com there until the Cloudflare tunnel replaces it. The Readwise filters are LaunchAgents on a calendar. All three run under servers-proxy (`~/.claude/m2/servers-proxy`): some feeds are on domains the M2's own NextDNS profile blocks, and the servers profile allows them. `data/` (the ledgers and state) was copied from nose; the taste note is the live vault's `/opt/notes/Fascinations.md`.

| file | what it does |
|---|---|
| `com.jasonbenn.jarvis-rss.plist` | the server, KeepAlive, log `~/Library/Logs/jarvis-rss.log` |
| `com.jasonbenn.jarvis-rss-paywall.plist` | daily 16:30 Pacific, `src/paywall.ts` |
| `com.jasonbenn.jarvis-rss-filter.plist` | daily 17:00 Pacific, `src/filter.ts` |
| `jarvis-rss-m2.env` | the environment of all three: `vault://` references (`jarvis-rss-anthropic-api-key`, `jarvis-rss-readwise-token`, `jarvis-rss-sentry-dsn`) the Vault fills at each start. Holds no secret |
| `post-deploy-m2.sh` | the puller's post_cmd: `bun install`, restart the server, wait for `/health` to report the checkout's sha |

## Install

```sh
cd ~/code/jarvis-rss && git pull --ff-only && bun install
for agent in com.jasonbenn.jarvis-rss com.jasonbenn.jarvis-rss-paywall com.jasonbenn.jarvis-rss-filter; do
  cp deploy/$agent.plist ~/Library/LaunchAgents/
  launchctl enable gui/$(id -u)/$agent
  launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/$agent.plist
done
echo '/Users/jasonbenn/code/jarvis-rss|main|deploy/post-deploy-m2.sh' >> ~/.claude/m2/deploys.conf
tailscale serve --bg --https=8450 http://127.0.0.1:3001
```

After a plist change: `launchctl bootout gui/$(id -u)/<label>`, copy it again, bootstrap again.

Check: `curl -s 127.0.0.1:3001/health` (reports the deployed sha), or `https://rss.jasonbenn.com/health`.
