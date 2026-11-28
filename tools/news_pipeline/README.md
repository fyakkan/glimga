# News pipeline (offline, Phase 4)

Runs on a developer machine only – **never** part of the app.

1. Read local Munich RSS feeds (check each feed URL first).
2. An LLM classifies each item positive / neutral / negative and writes a one-sentence summary
   **in our own words**. Strict exclusion: crime, accidents, deaths, political conflict, prices/rent.
3. Write `assets/data/good_news.json` (id, headline {de,en}, summary {de,en}, source, url, date,
   emoji, `sample: false`). Never store or show full article text.

## Secrets

Copy `.env.example` to `.env` and fill in the key **locally**. `.env` is gitignored. Never commit a
key, never paste it into Notion or chat channels.
