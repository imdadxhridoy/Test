# Free Stock Video (Radon Shadow)

Royalty-free stock video app. See the build plan doc for the 7-day roadmap.

- `worker/` – Cloudflare Worker proxy for Pixabay (hides API key, 24h KV cache).
- `stock_video_app/` – Flutter app (Riverpod, go_router, dio, Material 3 dark).

## Day 1 setup

### Worker
```
cd worker && npm install
npx wrangler login
npx wrangler kv namespace create CACHE      # paste the id into wrangler.toml
npx wrangler secret put PIXABAY_KEY         # your key from pixabay.com/api/docs
npm test                                    # local unit test
npx wrangler deploy
```
Local dev: `npx wrangler dev` (serves on :8787).

### App
Flutter is not generated here. On a machine with Flutter installed:
```
cd stock_video_app
flutter create . --project-name stock_video_app --org com.radonshadow --platforms android
```
Then set `applicationId "com.radonshadow.freestockvideo"` in `android/app/build.gradle`
and run `flutter run --dart-define=WORKER_URL=https://<your-worker>.workers.dev`.
