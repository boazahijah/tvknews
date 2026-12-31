# Arasiyal Seithi — Setup Guide

Everything in this project runs on **free tiers only** ($0/month): Supabase Free, Google AI Studio
free tier (Gemini), GitHub Actions (public repo), and Firebase Cloud Messaging (Spark plan).

This guide covers **Phase 1** (database + automated news pipeline) and the keys needed by the
**Phase 2** Flutter app. The app itself is documented in [`app/README.md`](../app/README.md).

---

## 1. What Phase 1 contains

| Path | Purpose |
| --- | --- |
| `docs/supabase_schema.sql` | Creates the single `news_cards` table, indexes, RLS public-read policy. |
| `docs/SETUP.md` | This guide. |
| `pipeline/main.py` | Fetch → dedupe → extract → Gemini → insert → FCM → 7-day cleanup. |
| `pipeline/requirements.txt` | Python dependencies. |
| `pipeline/fallback_images.json` | Optional, **empty by default** map of authorised generic fallback images. |
| `pipeline/direct_feeds.txt` | Optional list of extra RSS feed URLs (empty by default). |
| `.github/workflows/fetch_news.yml` | Cron `*/30 * * * *` + manual `workflow_dispatch`. |

> **Why is the workflow not inside `/pipeline`?** GitHub only executes workflow files stored in the
> repository-root `.github/workflows/` folder. The workflow itself runs `python main.py` with
> `working-directory: pipeline`.

---

## 2. Secrets & keys — the complete list

### Required for the pipeline (GitHub Actions secrets)

| Secret name | Where to get it | Notes |
| --- | --- | --- |
| `GEMINI_API_KEY` | [Google AI Studio → API keys](https://aistudio.google.com/app/apikey) → *Create API key* | Free tier. Used with `google-genai` and model `gemini-3.5-flash-lite`. |
| `SUPABASE_URL` | Supabase Dashboard → your project → **Project Settings → Data API / API** → Project URL | Looks like `https://<project-ref>.supabase.co`. No trailing slash needed. |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase Dashboard → **Project Settings → API keys** → `service_role` key (Reveal) | **Server-side only.** Bypasses RLS. Never put it in the Flutter app or commit it. |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Firebase Console → **Project settings → Service accounts → Generate new private key** (downloads a JSON file) | Paste the **entire JSON file content** as one secret. The pipeline skips FCM gracefully if this secret is absent/empty. |

### Optional pipeline settings (GitHub Actions **variables**, not secrets)

Set these under *Settings → Secrets and variables → Actions → Variables* only if you want to override defaults:

| Variable | Default | Meaning |
| --- | --- | --- |
| `GEMINI_MODEL` | `gemini-3.5-flash-lite` | Gemini model id. Leave unset unless you need to pin another model; if the model is retired (404), the run switches automatically to the replacement Google names in the error, or to the built-in fallback list. |
| `GEMINI_MAX_CALLS_PER_RUN` | `5` | Max Gemini requests per run. 48 runs × 5 = 240/day. Check your project's real limits in [AI Studio → Rate limits](https://aistudio.google.com/rate-limit). |
| `GEMINI_REQUEST_DELAY_SECONDS` | `6.5` | Pause between Gemini requests, keeps usage under the free-tier requests-per-minute limit. |
| `PIPELINE_MAX_CANDIDATES` | `40` | Max articles extracted/scanned per run. |
| `DIRECT_RSS_FEEDS` | *(empty)* | Comma- or newline-separated direct RSS/Atom feed URLs, merged with `pipeline/direct_feeds.txt`. |

Other optional environment variables (usable locally, not wired into the workflow): `GEMINI_DISABLE_THINKING`
(default `true`, sets thinking budget 0), `LOG_LEVEL` (default `INFO`).

> Never commit any key. If the repo is public (recommended — unlimited free Actions minutes), secrets
> can only live in **GitHub → Settings → Secrets and variables → Actions**.

### Keys needed later by the Flutter app (Phase 2/3 — not used by the pipeline)

| Key | Where to get it | How the app will get it |
| --- | --- | --- |
| `SUPABASE_URL` | Same as above | `--dart-define=SUPABASE_URL=...` |
| `SUPABASE_ANON_KEY` | Supabase → Project Settings → API keys → `anon` / `publishable` key | `--dart-define=SUPABASE_ANON_KEY=...` (safe to ship; RLS allows SELECT only) |
| `google-services.json` | Firebase Console → Project settings → Your Android app → download | Placed at `app/android/app/google-services.json` (Phase 2/3) |
| AdMob IDs | AdMob console | Real IDs configured: app `ca-app-pub-6011745360835714~3165865445`, banner `ca-app-pub-6011745360835714/3663403941`; `docs/app-ads.txt` has `pub-6011745360835714` |

---

## 3. Step-by-step setup

### Step 1 — Supabase (database)

1. Create a free project at [supabase.com](https://supabase.com) (choose a region near India, e.g. Mumbai/Singapore).
2. Open **SQL Editor → New query**, paste the whole of `docs/supabase_schema.sql`, and click **Run**.
   It is safe to re-run.
3. Confirm the `news_cards` table exists under **Table Editor**, and that RLS is enabled with a
   `SELECT` policy for `anon`/`authenticated`.
4. Copy the **Project URL** and the **`service_role`** key for the GitHub secrets below.
   (The newer `sb_secret_…` secret key also works in place of the legacy `service_role` JWT.)

### Step 2 — Google Gemini

1. Go to [Google AI Studio → API keys](https://aistudio.google.com/app/apikey) and create a key in a
   project with the free tier active. Copy it as `GEMINI_API_KEY`.
2. The pipeline calls `gemini-3.5-flash-lite` once per article with a forced JSON schema
   (`is_tvk_political`, `is_duplicate`, `category`, `tamil_headline`, `tamil_summary`).
   This is Google's documented replacement for `gemini-2.5-flash`, which was shut down for new API
   keys on 2026-12-01 (calling it returns `404 NOT_FOUND`). Do **not** set `GEMINI_MODEL` to
   `gemini-2.5-flash`.
3. If the chosen model is ever retired, the run automatically switches to the replacement model
   Google names in the 404 error (or the next one in the built-in fallback list) and continues; the
   `Run summary` shows the actual `gemini_model` used. Gemini 3.x models do not receive the deprecated
   `temperature`/`thinking_budget` fields; `gemini-3.5-flash-lite` already uses minimal thinking.
4. Free-tier limits change over time and are shown in [AI Studio → Rate limits](https://aistudio.google.com/rate-limit).
   The defaults (5 calls/run = 240/day, 6.5 s spacing) are sized for the free tier. If your project has
   a different quota, adjust `GEMINI_MAX_CALLS_PER_RUN` / `GEMINI_REQUEST_DELAY_SECONDS`.
   On `429` the pipeline backs off and retries, then stops AI work for that run (already accepted cards
   are still inserted and cleanup still runs).

### Step 3 — Firebase Cloud Messaging (push notifications)

1. Create a project in the [Firebase Console](https://console.firebase.google.com) (Google Analytics can be enabled — the app uses it in Phase 2).
2. Add an **Android app** with package name **`com.tvknews.tvk_news`** (the Flutter app's `applicationId`).
3. Cloud Messaging works on the Spark (free) plan; no billing account is needed for topic messaging.
4. Go to **Project settings → Service accounts → Generate new private key**, and download the JSON file.
5. Store the **whole JSON** as the `FIREBASE_SERVICE_ACCOUNT_JSON` GitHub secret.
   - It contains `private_key` with `\n` escapes; paste it exactly as it appears in the file.
   - Tip: to paste it safely as one line, run
     `python3 -c "import json,sys; print(json.dumps(json.load(open(sys.argv[1]))))" service-account.json | pbcopy`
     and paste the result.
   - The pipeline uses `firebase-admin` with FCM HTTP v1, so no legacy server key is needed.
6. When new cards are inserted, one notification is sent to topic **`tvk_news`** with
   `data: {"article_id": "<uuid>"}`. The app (Phase 2/3) subscribes to `tvk_news` on startup and
   uses the Android notification channel id `tvk_news`.
7. **Local testing without FCM:** simply leave `FIREBASE_SERVICE_ACCOUNT_JSON` unset — the pipeline logs
   `FCM skipped` and continues. It sends notifications only when at least one new card was inserted,
   and only for the newest inserted card.

### Step 4 — GitHub repository & Actions

1. Push this repository to GitHub. A **public** repo gets unlimited free Actions minutes; private repos
   have a monthly minutes cap that a 30-minute cron (≈1–2 min per run) can approach.
2. Add the **secrets** from Section 2 under *Settings → Secrets and variables → Actions → Secrets*:
   `GEMINI_API_KEY`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `FIREBASE_SERVICE_ACCOUNT_JSON`.
3. (Optional) Add any **variables** from Section 2 under the *Variables* tab.
4. Open the **Actions** tab → **Fetch TVK News** → **Run workflow** (`workflow_dispatch`).
5. Read the log. The last lines include a JSON summary such as:

   ```text
   Run summary: {"accepted": 4, "deleted_expired": 0, "fcm": "sent", "gemini_requests": 5, "inserted": 4, ...}
   ```

6. Check Supabase: `select count(*) from public.news_cards;` (or Table Editor) to confirm rows exist.

Scheduled runs then fire at minute 0 and 30 of every hour (UTC). GitHub may delay scheduled runs at
peak times, and disables schedules in repos with no activity for 60 days (re-enable from the Actions tab,
or use `workflow_dispatch`). Only one run executes at a time (`concurrency`).

---

## 4. Run the pipeline locally

```bash
cd pipeline
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

export GEMINI_API_KEY="..."
export SUPABASE_URL="https://<project-ref>.supabase.co"
export SUPABASE_SERVICE_ROLE_KEY="..."
# Optional: export FIREBASE_SERVICE_ACCOUNT_JSON="$(cat /path/to/service-account.json)"
# Optional: export DIRECT_RSS_FEEDS="https://publisher.example/rss.xml"
# Optional: export LOG_LEVEL=DEBUG

python main.py
```

- Python 3.10+ recommended (CI uses 3.12). Exit codes: `0` success, `1` finished with errors
  (details in the log; cleanup still ran), `2` missing/invalid configuration.
- FCM is skipped cleanly when `FIREBASE_SERVICE_ACCOUNT_JSON` is unset.
- To test with fewer calls: `GEMINI_MAX_CALLS_PER_RUN=2 PIPELINE_MAX_CANDIDATES=5 python main.py`.

---

## 5. What one pipeline run does

1. **RSS fetch** — 4 quoted Google News queries (`"Tamilaga Vettri Kazhagam"`, `"TVK Vijay"`,
   `"தமிழக வெற்றிக் கழகம்"`, `"தவெக"`, each limited to `when:7d`) × 2 editions (Tamil `hl=ta`, English
   `hl=en-IN`) = 8 feeds, plus any direct feeds. Feed errors are logged and skipped.
2. **Exact-URL dedupe** — URLs are canonicalised (tracking params such as `utm_*`, `oc`, `gclid`
   removed), deduped within the run and against every `original_url` already in Supabase. Google News
   links are decoded to the real publisher URL first (via Google's own batchexecute endpoint, the same
   call the Google News page makes). Items older than 7 days are skipped.
3. **Article extraction** — page HTML is fetched and clean text is extracted with `trafilatura`
   (with a BeautifulSoup `<p>` fallback). `og:image` (then `twitter:image` / `link[rel=image_src]`) is
   read from the same page only. Site logos, icons, SVG/ICO and known generic placeholders are rejected.
   If no valid image exists, the row gets an optional authorised fallback from `fallback_images.json`,
   otherwise `image_url = null`.
4. **One Gemini call per article** — `gemini-3.5-flash-lite` receives the article (title, source, time, URL, text ≤ 6,000
   chars) plus the 50 most recent `tamil_headline` rows, and returns strict JSON. Newly accepted
   headlines are added to that list immediately so two outlets covering the same event are not both
   inserted in one run.
5. **Insert** — only rows with `is_tvk_political == true` AND `is_duplicate == false` (and valid Tamil
   headline + summary). Inserts use `on_conflict=original_url` with `ignore-duplicates`.
6. **FCM** — if ≥ 1 row was inserted, one high-priority notification for the newest inserted card goes
   to topic `tvk_news` with `data.article_id`.
7. **Cleanup** — `DELETE` rows where `published_at < now() - 7 days` (runs even if earlier steps failed).

---

## 6. Configuration files

### `pipeline/fallback_images.json`

All entries are `null` by default: an article without a valid `og:image` simply has `image_url = null`,
and the app hides the image area. If you own (or have a clear licence for) **generic** archive artwork —
e.g. an archive portrait hosted in this repo — add it like this:

```json
{
  "default": null,
  "category_images": {
    "Vijay – Political Updates": {
      "url": "https://raw.githubusercontent.com/<owner>/<repo>/main/pipeline/assets/fallback/vijay-archive.jpg",
      "image_source": "TVK News file image – archive portrait"
    }
  }
}
```

- Keys must be one of the 8 category strings below. Precedence: `category_images[category]` → `default` → `null`.
- The URL must be a direct `http(s)` image URL (no SVG/ICO). Invalid entries are ignored (→ `null`).
- **Never** put event-specific or unrelated news photos here. A breaking event must never display an old
  event photo; when unsure, leave it `null`.

### `pipeline/direct_feeds.txt`

Optional: one direct RSS/Atom URL per line (`#` comments allowed). Merged with the `DIRECT_RSS_FEEDS`
variable. Google News queries are always fetched automatically. Only add URLs you have verified work.

---

## 7. Category keys (database) ↔ Tamil labels (app, Phase 2)

| `news_cards.category` (DB / pipeline) | App filter label |
| --- | --- |
| *(all)* | அனைத்தும் |
| `Vijay – Political Updates` | விஜய் – அரசியல் |
| `TVK Party News` | தவெக கட்சிச் செய்திகள் |
| `TVK Office Bearers` | நிர்வாகிகள் |
| `TVK Members` | தவெக உறுப்பினர்கள் |
| `Party Events and Meetings` | மாநாடுகள் & கூட்டங்கள் |
| `Political Reactions` | அரசியல் எதிர்வினைகள் |
| `TVK Controversies` | சர்ச்சைகள் |
| `Important Announcements` | முக்கிய அறிவிப்புகள் |

The category strings contain an en dash (`–`, U+2013) in `Vijay – Political Updates`. They are enforced
by a `CHECK` constraint in the schema and by the `CategoryName` enum in `pipeline/main.py`.

---

## 8. Verification checklist

- [ ] `docs/supabase_schema.sql` ran without errors; `news_cards` has RLS enabled and only a public `SELECT` policy.
- [ ] All four Actions secrets are saved (or at least the three required ones).
- [ ] Manual **Fetch TVK News** run completes with `Run finished successfully.`
- [ ] `select count(*) from public.news_cards;` returns rows; `tamil_headline` / `tamil_summary` are in Tamil.
- [ ] Rows have `image_url` only when the publisher page exposed one (or a fallback was configured).
- [ ] With FCM configured, the log shows `FCM sent to topic tvk_news (message id: ...)`.
- [ ] Rows older than 7 days are removed on later runs.

Useful SQL:

```sql
select count(*) from public.news_cards;
select category, count(*) from public.news_cards group by 1 order by 2 desc;
select tamil_headline, source_name, image_url is not null as has_image, published_at
  from public.news_cards order by published_at desc limit 10;
```

---

## 9. Troubleshooting

| Symptom | Likely cause / fix |
| --- | --- |
| `Configuration error: Missing required environment variable(s)` (exit 2) | Add the missing GitHub secret(s), or export them locally. |
| Gemini `429 RESOURCE_EXHAUSTED` | Free-tier rate/daily limit reached. The run stops AI work, keeps accepted cards, exits 1. Lower `GEMINI_MAX_CALLS_PER_RUN` / raise `GEMINI_REQUEST_DELAY_SECONDS`, or wait for quota reset. |
| Gemini `404 NOT_FOUND` / "model ... is no longer available" | The configured model was retired (this happened to `gemini-2.5-flash`). Current code switches automatically to Google's suggested replacement; if you pinned an old model in the `GEMINI_MODEL` variable, delete that variable or set it to `gemini-3.5-flash-lite`. |
| Gemini `400 INVALID_ARGUMENT` mentioning `temperature` or `thinking` | Should not occur with the default model (these legacy fields are only sent to Gemini 2.x). If you pinned a Gemini 3.x model and see this, update the code or set `GEMINI_MODEL=gemini-3.5-flash-lite`. |
| Gemini `401/UNAUTHENTICATED` or `403` | Invalid `GEMINI_API_KEY` or API not enabled for that key's project. |
| Supabase `401` / `403` / `42501` | Wrong key, or schema/grants not applied. Use the `service_role` key and re-run the schema SQL. |
| `inserted: 0` on the first run | All candidates were non-TVK, duplicates, or Gemini quota was hit — check the log counters in the summary line. |
| `original_url` is still a `news.google.com` link | Google changed its decoding flow or the link could not be decoded; the card still opens in a browser and uses the RSS title/snippet as text. Title-only cards may be skipped if no usable text exists. |
| FCM `failed` in the summary | Check that the whole service-account JSON was pasted, that the private key is intact, and that the Firebase project has Cloud Messaging enabled. Data was still inserted. |
| Scheduled workflow did not run | GitHub delays cron during peak load; schedules pause after 60 days without repo activity. Use *Run workflow* to trigger manually. |
| Scheduled run cancelled/queued | The `concurrency` group prevents overlapping runs; a new run waits for the current one. |

---

## 10. Phase 2 — Flutter app (`/app`, built)

The Tamil-only Android app lives in `app/`; see [`app/README.md`](../app/README.md) for the full
guide (architecture, Firebase wiring, AdMob, tests). Quick start:

```bash
cd app
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-or-publishable-key>
```

What it includes:

- Inshorts-style horizontal swipe cards showing the newest 20 `news_cards`. Each card is
  self-contained: image (only when `image_url` is set), Tamil category pill, relative time,
  bold Tamil headline, the complete Tamil summary and source + date — read entirely in-app,
  nothing opens an external browser. Long summaries scroll vertically inside the card.
- One-time animated first-run tutorial (gliding left arrow + "இடதுபுறம் ஸ்வைப் செய்யவும்",
  `புரிந்தது` button) saved in `shared_preferences` (`tvk_news_swipe_tutorial_seen_v1`).
- The 9 Tamil category filters (Section 7 table), each with its own 20-card `shared_preferences`
  cache and offline fallback notice.
- Tamil disclaimer "இது ஒரு சுயேச்சையான செய்தித் தொகுப்பாளர்…" in the ⓘ *About* sheet and on the
  article detail screen.
- Firebase: FCM topic `tvk_news` + `article_id` deep link, notification channel
  `tvk_news`, Android 13 `POST_NOTIFICATIONS` permission, and `card_viewed` / `article_opened`
  Analytics events. Enabled by `app/android/app/google-services.json` (project
  `tvkdailynews-f185f`); the pipeline still needs the `FIREBASE_SERVICE_ACCOUNT_JSON` secret for
  sending. Without the file, everything Firebase-related stays off automatically.
- **Saved stories ("சேமித்தவை")**: bookmark button on every feed card and article page; the
  bookmarks button at the left of the home app bar (with count badge) lists saved stories for
  offline reading, with remove + undo. Full cards are stored on-device (`tvk_news_saved_v1`, up
  to 200) so they survive the pipeline's 7-day cleanup.
- **Share as a Tamil image card**: share button on feed cards and the article page opens a
  preview of a branded 1080×1350 PNG (brand header with the app mark, category,
  headline, summary, source/date, red-to-gold accent bars) and sends the image + Tamil caption
  through the system share sheet (`share_plus`) for WhatsApp, Status, Instagram, etc. Always
  uses the light brand palette and no network images, so it works offline/in dark mode.
- **Reader settings** (tune icon beside the category chips): four text sizes (`சிறியது` 0.9×,
  `சாதாரணம்` 1.0×, `பெரியது` 1.15×, `மிகப் பெரியது` 1.3× applied on top of the system font
  scale), **dark mode** (matching warm dark theme; splash stays red) and **data saver**
  ("உரை மட்டும் முறை") which skips all article images and shows a text-only notice on the
  feed. Settings apply live and persist on-device (`tvk_news_settings_*_v1`).
- Real AdMob IDs for the bottom banner on the home feed, article page and saved stories list
  (see `app/lib/config/app_config.dart` and `app/android/app/src/main/AndroidManifest.xml`;
  temporarily swap in Google's test IDs for dev builds without serving live ads).
- Play **In-App Review** prompt (`in_app_review`): after 3 different days of use and 8 stories
  read, the native Play rating card (stars + optional comment) is requested automatically,
  at most once every 30 days. Play does not reveal whether the user actually reviewed, so the
  cooldown applies regardless. No pre-prompt or button is used, per Google's guidelines.
  It only shows for builds installed from Google Play (internal testing track or
  production); sideloaded APKs complete the request silently. For Play testing, lower the
  gate with `--dart-define=REVIEW_MIN_DAYS=1 --dart-define=REVIEW_MIN_CARDS=1` (production
  builds keep the 3/8 defaults).
- Neutral brand theme (light and warm dark): light/ivory app bar (warm dark surface in dark
  mode) with the app mark (`BrandMark`, from `assets/images/app_icon.png`)
  beside the title and a thin smooth red-to-gold accent bar beneath it (also on each card),
  red `#C1121F` and golden-yellow `#FFC72C` accents, warm cream background, and category
  pills in a red/maroon/gold family. Colour constants live in `app/lib/theme/app_theme.dart`.
  The header is intentionally light so red-backed news photos do not blend into it.
- App icon and animated splash: the supplied stylised portrait illustration on a red-and-gold
  backdrop (`app/design/icon_source.png`; watermark removed), generated by
  `python3 app/design/make_app_icon.py` — used full-bleed as the adaptive background layer with
  a transparent foreground. Adaptive launcher icon
  (`flutter_launcher_icons`) and a native splash in `#B0111E` (`flutter_native_splash`,
  including Android 12+ system splash) hand over seamlessly to the animated Flutter splash
  (warm glow, golden sparkles, the app mark pops and glides up, `Arasiyal Seithi` title,
  `தவெக மற்றும் விஜய் செய்திகள்` tagline, red-to-gold accent bar) while services initialise
  behind it. The launcher label, in-app title, splash title and About header all use the
  neutral app name **Arasiyal Seithi** (`TamilTexts.appName` + `AndroidManifest.xml`);
  TVK/Vijay remain the editorial focus in the tagline, categories, stories and store
  description only. The package ID `com.tvknews.tvk_news` and FCM/channel id `tvk_news` are
  unchanged. A 512px `play_store_icon_512.png` is ready for the Phase 3 store listing.
- Noto Sans Tamil font (OFL) bundled in `app/assets/fonts/`.

No extra pipeline secrets are needed for the app. Firebase is optional and can be added later:
the pipeline keeps skipping FCM until `FIREBASE_SERVICE_ACCOUNT_JSON` is set, and the app enables
FCM/Analytics automatically once `google-services.json` is present.

### Phase 2 verification checklist

- [ ] `cd app && flutter analyze` → no issues.
- [ ] `cd app && flutter test` → all tests pass.
- [ ] Launcher shows the new illustrated app icon and launch plays the animated Arasiyal Seithi splash (native → sparkles + app mark → title/tagline/accent bar → zoom-fade into the feed).
- [ ] `flutter run --dart-define=...` shows real Tamil cards from your Supabase project.
- [ ] Category chips filter cards; swipe left/right moves between cards; each card shows the full news in-app (no external browser).
- [ ] First launch shows the animated left-swipe tutorial; it is not shown again after dismissal/relaunch.
- [ ] Airplane mode after one load shows the cached cards with the offline notice.
- [ ] Bookmark a card or article → the home bookmarks badge increments and the saved story opens offline from "சேமித்தவை"; removing it offers undo.
- [ ] Share icon → branded image preview → share sheet sends the 1080×1350 PNG + Tamil caption (e.g. to WhatsApp/Notes).
- [ ] Tune icon → change text size (applies live), toggle dark mode (whole app turns warm dark) and data saver (article/saved images disappear, feed shows the text-only notice); relaunch keeps them.
- [ ] ⓘ shows the Tamil disclaimer and contact email; the bottom banner shows Google's test ad (on a device with Play services).
- [ ] Open an article → "தவறு தெரிவிக்க" under the disclaimer → pick a reason, optionally add a note, send → "தவறு பதிவு செய்யப்பட்டது. நன்றி!" (requires the `story_reports` SQL to have been run; otherwise a Tamil retry message appears).

### Phase 3 — Google Play release (started 27 Dec 2026)

See [`docs/PLAY_STORE_RELEASE.md`](PLAY_STORE_RELEASE.md) for the full runbook. Status:

- **Done:** upload keystore created (`app/android/app/upload-keystore.jks`, git-ignored),
  release signing wired in `app/android/app/build.gradle.kts`, version `1.0.2+3`, signed-AAB
  script `scripts/build_play_release.sh` (refuses Google TEST AdMob IDs), store graphics
  (`app/store/listing/`), Tamil + English listing copy, bilingual privacy policy
  (`docs/privacy.html`, contact `sisuengine@gmail.com`), the in-app "தவறு தெரிவிக்க"
  report sheet writing anonymous rows to `story_reports`, real AdMob IDs + `docs/app-ads.txt`
  (`pub-6011745360835714`), the Misleading Claims fix from `1.0.1+2` (every article has a
  tappable original-source link with URL shown, official government source links `india.gov.in`,
  `pib.gov.in`, `eci.gov.in`, `mygov.in`, `meity.gov.in`, and an explicit disclaimer that the
  app does not represent any government body or political party), and the **Impersonation
  de-branding** in `1.0.2+3`: neutral `Arasiyal Seithi` title + supplied portrait illustration
  icon (`app/design/icon_source.png`), all party flag artwork/elephant/medallion assets removed,
  TVK/Vijay covered as the news topic and tagline `தவெக மற்றும் விஜய் செய்திகள்`. Note: the
  illustrated icon still depicts a political figure on party colours and may be flagged under
  Impersonation again.
- **Needs you:** re-run `docs/supabase_schema.sql` in the Supabase SQL Editor to create
  `story_reports`, GitHub Pages enabled for `/docs` (serves `index.html` + `privacy.html` at
  `/tvknews/`) and root `app-ads.txt` hosted at `https://boazahijah.github.io/app-ads.txt` via
  the `boazahijah/boazahijah.github.io` repo, with that website added to the Play listing.
- **After the first internal-testing install:** verify the real AdMob banner, push notification,
  and the in-app review card on the Play-installed build.
