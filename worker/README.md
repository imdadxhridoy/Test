
## AI tools (optional)
`npx wrangler secret put ANTHROPIC_KEY` enables /ai (script, hashtags, translate, captions). Without it the app shows "AI unavailable". Limits: 10 uses/device/day and 3000/day total (override with vars `AI_DAILY_LIMIT`, `AI_GLOBAL_DAILY_LIMIT`; model via `AI_MODEL`). Watch your Anthropic spend.
