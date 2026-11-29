# jarvis-rss

RSS feed aggregator with enrichment (archive.today links for paywalled content).

## Development

```bash
bun run dev      # Start dev server with hot reload (port 3000)
bun run feeds    # List all feeds via CLI
```

## Deployment

```bash
make deploy      # git push; jb-m2-pro's puller pulls main and restarts the server
make health      # the live /health, with its sha
```

The server and both filters run on jb-m2-pro as LaunchAgents, secrets from the Vault (`deploy/README-m2.md`). The server is on 127.0.0.1:3001; rss.jasonbenn.com reaches it through nose's nginx and tailscale serve :8450. There is no SSH to the M2: to look at logs (`~/Library/Logs/jarvis-rss*.log`), start a session there.

## Feed filter

`src/filter.ts` runs nightly at 17:00 Pacific on jb-m2-pro (`deploy/com.jasonbenn.jarvis-rss-filter.plist`, log `~/Library/Logs/jarvis-rss-filter.log`). It judges documents that arrived in Reader's `feed` location since the watermark in `data/filter-state.json` against the `## Now`, `## Long questions` and `## Taste` sections of Jason's vault note `/opt/notes/Fascinations.md` (env `TASTE_PATH`; read fresh each run, never written; synced from his Mac) plus his 40 latest hand saves, using `claude-sonnet-5-5`. Every arrival except YouTube Shorts is scored; the highest scores >= `KEEP_THRESHOLD` get a one-line why as their summary (no tag: `pick` marks Jason's hand-curated reads) until 20 have been kept that Pacific day (`DAILY_BUDGET`, counted in `data/filter-state.json`); the rest, including over-budget items and lower-scored duplicates of the same post from another feed (same normalized url or title), are deleted from Reader. If the note is missing or those sections are empty, the run warns to Sentry and skips, deleting nothing. A keep is never judged again because its id is in the ledger. Opened, tagged, noted or progressed documents, and anything outside `feed`, are never touched (guards and tests in `src/filter.test.ts`). Every judgment is appended to `data/filter-ledger.jsonl` before any write, and that ledger is the only way back: to re-save a deleted item, `jq -r 'select(.action=="delete" and (.title|test("<words>";"i"))) | .url' data/filter-ledger.jsonl` and POST each url to `https://readwise.io/api/v3/save/` with `{"url": "<url>"}` and `Authorization: Token $READWISE_TOKEN`. Try it with `bun run src/filter.ts --dry-run --since <iso>` (writes ledger rows with action `dry-run`, touches nothing in Reader). `src/sweep.ts [--dry-run]` is the one-off backlog sweep: it classifies every feed (by YouTube channel or source host) as timeless, topical or low into `data/feed-classes.json`, then deletes never-touched feed documents from topical and low feeds, ledgered as `sweep-delete` (a 404 adds a `sweep-gone` row; any other failed DELETE aborts). Keys that lump several feeds (`email:*`, `archive.today`) are never swept, and only `--dry-run` classifies new feeds: the real run refuses to start if any is unclassified. Launch long runs with `setsid nohup bun run src/sweep.ts >> ~/.local/state/feed-sweep.log 2>&1 < /dev/null &` so they outlive the launching session; plain `nohup` died with its shell partway through the first sweep.

`src/paywall.ts [--dry-run]` runs daily at 16:30 Pacific on jb-m2-pro (`deploy/com.jasonbenn.jarvis-rss-paywall.plist`, log `~/Library/Logs/jarvis-rss-paywall.log`) and deletes paywall teasers from `feed`: never-touched RSS documents (not YouTube, podcasts, emails, Foreign Affairs, the Economist or archive proxy) whose body ends in "Read more" or a paid-subscriber notice, and only when the post's public Substack API (`<origin>/api/v1/posts/<slug>`) says its audience is not `everyone` and Reader holds under 80% of its words; an API that does not answer leaves the item alone. Each delete is ledgered as `paywall-delete` (re-save it the same way as above), and the run prints per-feed counts of stubs out of feed size.
