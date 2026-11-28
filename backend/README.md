# NEXUS AI — v1.0

Single-owner prototype, mobile-first. No paid model required to run the rule-based fallback. The standalone preview is a local demonstration and does not run in the background. The Node server runs scheduled internal tasks even when the phone is closed, provided the host is awake.

## Start
Requires Node.js 22+. No npm dependencies. On a private machine:

```sh
export NEXUS_TOKEN="$(node -e 'console.log(require("crypto").randomBytes(32).toString("hex"))')"
echo "$NEXUS_TOKEN" # keep private
npm start
```
Open http://127.0.0.1:3000 and enter the token. Test with `npm test`. Never put the token or key in GitHub or client JavaScript.

For optional actual model generation, set `AI_GATEWAY_API_KEY` and `AI_MODEL` (a current provider/model ID from https://vercel.com/ai-gateway/models). The server calls the Vercel AI Gateway Chat Completions API; each model mission uses one specialist call and one independent review call. Default maximum 30 calls per UTC day, configurable via `MAX_DAILY_MODEL_CALLS`. Provider charges may apply; this is a call count, not a dollar cap. Model errors are recorded and never represented as successful work. No external search or action tool is connected. AI review is not independent evidence verification.

## iPhone hosting
Deploy this Node service to an always-on host with a persistent disk or Docker volume at `/data`; use `HOST=0.0.0.0`, a strong secret token, and HTTPS via the host. The Dockerfile is included. Make sure the volume is writable by the container's node user. Store the token and model credentials in server environment variables. In Safari open the private HTTPS URL, Share → Add to Home Screen. This project is **not** directly deployable as a Vercel serverless function: the worker and file store need a persistent host. A Vercel-native upgrade would use durable database storage plus scheduled/durable execution (e.g., Workflow), instead of this process timer. Nothing has been deployed by this package.

## Architecture
UI → authenticated JSON API → single-process queue and scheduler → keyword router → specialist role → verification model → task result and audit history. Scope-matched memory notes are included in model prompts; data is stored in an atomic JSON file on the server. Scopes are labels, not security boundaries. On server restart in-progress tasks are marked failed, queued tasks survive. Pause aborts current generation when possible and requeues it; it cannot undo already incurred model usage. Recurring tasks generate a new queued instance after completion/failure, and cancellation stops a queued instance from recurring. Time intervals are elapsed hours, not calendar/DST aware. Queue limit 1,000, memory limit 500. Export is a JSON snapshot; restore is not implemented. Do not use client identifiers, account numbers, SSNs, medical records or passwords in this prototype. Data is not encrypted at rest by the app. Use encrypted storage and backups, proper multi-user auth, rate limits and retention policies before production. External email, financial transactions, disputes, web browsing, file OCR, and arbitrary code execution are deliberately absent. The agent can draft only from supplied text; the model receives that text if enabled. No automatic memory writes from model outputs. 

## Next phase
Durable database and worker leases; authenticated file ingestion and encrypted per-client access; source-backed research; narrowly scoped external tools with authorization policies; spending budgets; deployment monitoring; production identity management. Never auto-file unverified disputes or claim identity theft without evidence.
