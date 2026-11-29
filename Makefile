# Deploy: push main; jb-m2-pro's puller deploys it within a minute (deploy/README-m2.md)
deploy:
	git push

# Check the live server
health:
	curl -s https://rss.jasonbenn.com/health

# Refresh data/eval-set.jsonl from Reader (reads only) and print counts
eval-set:
	set -a; . ~/.claude/skills/readwise/.env; set +a; bun run src/eval-set.ts --summary

# Judge the eval set with a prompt from src/eval-prompts.ts (P=baseline), then report it
eval:
	bun run src/eval.ts --prompt $(or $(P),baseline) && bun run src/eval.ts --report $(or $(P),baseline)

.PHONY: deploy health eval-set eval
