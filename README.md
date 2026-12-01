# Free Stock Video (Radon Shadow)

Royalty-free stock video app for US short-form creators (Reels, Shorts, TikTok-style edits). Primary market: United States (English).

- `worker/` — Cloudflare Worker that proxies Pixabay (hides the API key, 24h KV cache).
- `stock_video_app/` — Flutter app (Riverpod, go_router, dio, Hive, AdMob, Play Billing, Firebase).
- `docs/` — privacy policy, Play Store listing text.

**Features (MVP complete):** home with trending + category chips + infinite grid · search with recent/trending · full-screen vertical preview · SD free / HD via rewarded ad · My Downloads (offline) · Favorites · share video file · Remove Ads (one-time purchase, localized price) · UMP consent · Pixabay credit everywhere · offline banner · in-app review after 3rd download · interstitial every 3rd download (not first session, ≥60s apart).
_Also included: Hindi + Bangla UI (Settings → Language) and a **Quick editor** (My Downloads → Edit: trim, 9:16 crop, text overlay, optional music from your device; on-device Media3 export)._

**Also in the app:** editor speed (0.5–2x), filters, original/music volume, video compressor, extract audio; AI tools tab (script, hashtags, translate, captions via the Worker; voiceover with the phone's built-in voice).

**Deliberately not built, and why:** (0) *Video downloader from social links* and *copyright checker* — the first breaks TikTok/Instagram terms and Google Play policy on copyrighted content; the second can't be done reliably and claiming it is a misleading-claims rejection risk. (A) *AI text-to-video / image-to-video* — needs a paid video-generation API; add after choosing a provider and a credit model.

Older notes: (1) *Music tab* — Pixabay's public API covers images and videos only, so there is no free music feed to plug in; pick a licensed music API (e.g. a CC/royalty-free provider whose terms allow in-app use) before building it. (2) *AI captions* — needs a paid AI backend plus server-side purchase verification; add it only once the base app has users.

## 1. Deploy the Worker
```
cd worker && npm install
npx wrangler login
npx wrangler kv namespace create CACHE      # paste id into wrangler.toml
npx wrangler secret put PIXABAY_KEY         # free key: pixabay.com/api/docs
npm test && npx wrangler deploy             # note the https://….workers.dev URL
```

## 2. Run the app
```
cd stock_video_app && flutter pub get
flutter run --dart-define=WORKER_URL=https://<your>.workers.dev
```
Debug builds use Google's **test** ad units, so ads are safe to click.

## 3. Optional Firebase (analytics + crashes)
Create a Firebase project, add Android app `com.radonshadow.freestockvideo`, download
`google-services.json` into `stock_video_app/android/app/`. The Gradle plugins apply automatically when the file exists; without it the app still runs.

## 4. Release build
1. In AdMob create an Android app + banner/interstitial/rewarded units. Put the **App ID** in
   `android/app/src/main/AndroidManifest.xml` (replace the test id `ca-app-pub-3940256099942544~3347511713`).
2. Create your upload key and keep it safe (backed up, never committed):
   `keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   then create `android/key.properties`:
   ```
   storePassword=…
   keyPassword=…
   keyAlias=upload
   storeFile=/absolute/path/upload-keystore.jks
   ```
3. Build:
```
flutter build appbundle --release \
  --dart-define=WORKER_URL=https://<your>.workers.dev \
  --dart-define=ADMOB_BANNER=ca-app-pub-xxx/yyy \
  --dart-define=ADMOB_INTERSTITIAL=ca-app-pub-xxx/yyy \
  --dart-define=ADMOB_REWARDED=ca-app-pub-xxx/yyy \
  --dart-define=PRIVACY_URL=https://<your-hosted-privacy-policy>
```
4. Play Console: create the in-app product **`remove_ads`** (non-consumable) and set price tiers; upload the `.aab` to closed testing (12 testers × 14 days for new personal accounts); fill listing from `docs/play-store-listing.md`; host `docs/privacy-policy.md` (e.g. GitHub Pages) and set its URL.

## App family (one codebase, three apps)
| Flavor | App name | Package | Categories |
|---|---|---|---|
| `stock` | Free Stock Video | com.radonshadow.freestockvideo | cinematic, aesthetic, gym, holidays… |
| `gym` | Gym Motivation Videos | com.radonshadow.gymmotivationvideos | workout, bodybuilding, cardio, yoga… |
| `holiday` | Holiday Video Backgrounds | com.radonshadow.holidaybackgrounds | christmas, new year, halloween, snow… |

Build each (replace `gym` with `stock` / `holiday`):
```
flutter build appbundle --release --flavor gym --dart-define=FLAVOR=gym \
  --dart-define=WORKER_URL=… --dart-define=ADMOB_BANNER=… (per-app AdMob units)
```
Per app you still need: its own AdMob app + units (put the App ID in `productFlavors` in `android/app/build.gradle.kts`), its own `remove_ads` product in Play Console, and its own store listing. Each flavor has a distinct icon (`android/app/src/<flavor>/res`).

**Play policy warning:** Google rejects "repetitive content" / spam apps that are near-identical copies. Give each app a real purpose, its own screenshots, description and features, and don't publish many look-alikes at once. Start with one, measure, then add the next.
