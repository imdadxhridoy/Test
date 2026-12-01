# Free Stock Video (Radon Shadow)

Royalty-free stock video app for US short-form creators (Reels, Shorts, TikTok-style edits). Primary market: United States (English).

- `worker/` — Cloudflare Worker that proxies Pixabay (hides the API key, 24h KV cache).
- `stock_video_app/` — Flutter app (Riverpod, go_router, dio, Hive, AdMob, Play Billing, Firebase).
- `docs/` — privacy policy, Play Store listing text.

**Features:** one app with every kind of Pixabay video (19 category chips: nature, cinematic, aesthetic, animation, abstract, technology, motivation, workout, holidays, city, travel, animals, food, love, gaming, backgrounds, sky, sports, business) · trending row · search with recent/trending · full-screen vertical preview · SD free / HD via rewarded ad · My Downloads (offline) · Favorites · share · quick editor (trim, 9:16 crop, speed, filters, text, music from device, volume, compress, extract audio) · Hindi/Bangla/English UI · ads via AdMob (banner, interstitial, rewarded) with consent · Pixabay credit everywhere.

**Single data source: the Pixabay API only** (through the Worker). No other APIs, no purchases, no accounts.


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
4. Play Console: upload the `.aab` to closed testing (12 testers × 14 days for new personal accounts); fill listing from `docs/play-store-listing.md`; host `docs/privacy-policy.md` (e.g. GitHub Pages) and set its URL.
