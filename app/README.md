# TVK Daily News — Flutter app (Phase 2)

Tamil-only Android news app that reads the `news_cards` table written by the
Phase 1 pipeline. Inshorts-style horizontal swipe cards (each card holds the
image, headline and complete Tamil summary — read entirely in-app), 8 category
filters, a one-time animated swipe tutorial on first launch, offline cache of
the latest 20 cards per feed, optional push notifications (FCM) and Firebase
Analytics, saved stories (readable offline even after Supabase's 7-day cleanup),
share-as-Tamil-image-card for WhatsApp/Status/Instagram, and reader settings for
text size, dark mode and a text-only data-saver mode. A bottom AdMob banner sits
on the home feed, the article page and the saved-stories list. The UI is themed
around the TVK party colours — the deep red and golden yellow of the TVK flag,
with a matching warm dark theme.

Everything here uses free tiers and Google's **test** AdMob IDs.

---

## What is inside

| Path | Purpose |
| --- | --- |
| `lib/main.dart` | Locks portrait, loads reader settings, and draws the animated splash via `StartupGate`. `TvkNewsApp` applies dark/light theme and the chosen text size live. |
| `lib/screens/splash_screen.dart` | Animated TVK splash (medallion, grey trunk-raising elephants, golden sparkles, title, tagline, flag ribbon) matching the native splash's first frame. |
| `lib/widgets/trunk_elephant.dart` | The grey elephant cut directly from the TVK flag artwork (`assets/images/flag_elephant.png`); leans in on arrival, then rears up into the exact flag pose (bent raised front legs, trunk up). Used in mirrored pairs on the splash. |
| `lib/screens/startup_gate.dart` | Runs bootstrap behind the splash, mounts `HomeScreen` underneath once ready, then zoom-fades the splash away. |
| `lib/services/app_bootstrap.dart` | Startup work behind the splash: Supabase, optional Firebase, AdMob, review session counter. |
| `lib/config/app_config.dart` | `--dart-define` values, FCM topic `tvk_news`, cache/fetch limits (20), real AdMob app/banner IDs. |
| `lib/config/tamil_texts.dart` | App name/tagline/version and the Tamil non-affiliation disclaimer (government + party) and government-information disclaimer. |
| `lib/config/official_sources.dart` | Official government portals linked for verifying government information: `india.gov.in`, `pib.gov.in`, `eci.gov.in`, `mygov.in`, `meity.gov.in`. |
| `lib/models/news_category.dart` | Exact DB category strings and the 9 Tamil filter labels. |
| `lib/models/news_card.dart` | `news_cards` row model (`fromJson` / `toJson`). |
| `lib/models/app_settings.dart` | Reader settings model: text scale choices (`0.9`, `1.0`, `1.15`, `1.3`), dark mode, data saver. |
| `lib/models/story_report.dart` | Anonymous "தவறு தெரிவிக்க" report model: reasons, Tamil labels and JSON payload. |
| `lib/services/supabase_service.dart` | Read-only news queries (newest 20, optional category filter, by id); insert-only `story_reports` submission. |
| `lib/services/story_report_service.dart` | Sends a report to `public.story_reports` (insert-only for anon; no account, no personal data). |
| `lib/services/external_link.dart` | Opens source/official links in the device browser (`url_launcher`, external application mode) with a Tamil failure message. |
| `lib/services/news_cache.dart` | `shared_preferences` cache: 20 cards per feed (`tvk_news_feed_v1_*`). |
| `lib/services/news_repository.dart` | Network first, cache fallback; resolves notification `article_id`. |
| `lib/services/notification_service.dart` | FCM permission, topic subscription, foreground + tap streams. |
| `lib/services/tutorial_store.dart` | Remembers the one-time swipe tutorial (`tvk_news_swipe_tutorial_seen_v1`). |
| `lib/services/saved_stories_store.dart` | On-device saved stories in `shared_preferences` (`tvk_news_saved_v1`, newest first, up to 200, full cards stored for offline reading). |
| `lib/services/app_settings_store.dart` | Persists reader settings (`tvk_news_settings_*_v1`) and `AppSettingsController`, which saves changes in order so the latest choice always wins. |
| `lib/services/story_share_service.dart` | Writes the Tamil caption and hands the PNG + text to the system share sheet (`share_plus`). |
| `lib/services/analytics_service.dart` | `card_viewed` and `article_opened` events (no-op without Firebase). |
| `lib/services/review_service.dart` | Play In-App Review prompt after 3 days + 8 stories read (30-day cooldown, no custom pre-prompt; thresholds overrideable with `REVIEW_MIN_DAYS`/`REVIEW_MIN_CARDS` dart-defines for Play testing). |
| `lib/services/ads_service.dart` | Initialises the Mobile Ads SDK. |
| `lib/theme/app_theme.dart` | TVK flag palette (red `#C1121F`, yellow `#FFC72C`), warm neutrals, red/gold category accents, matching warm dark palette, Material 3 themes, `NotoSansTamil` font, theme-aware `*Of(context)` colour helpers. |
| `lib/screens/home_screen.dart` | Light/dark app bar with the TVK flag badge and title/tagline centred + flag ribbon, saved-stories badge button, category chips + settings button, data-saver notice, horizontal `PageView` feed, tutorial overlay, states, deep links. |
| `lib/screens/card_detail_screen.dart` | Full-screen in-app article view opened from the feed or a notification tap, with share-as-image and save/unsave actions in the app bar, a tappable original-source link, the official government source links + non-affiliation disclaimer, and a "தவறு தெரிவிக்க" button. |
| `lib/screens/saved_stories_screen.dart` | "சேமித்தவை" list of saved stories with remove + undo, offline note, empty state and tap-through to the article. |
| `lib/widgets/` | `NewsCardView`, `CardImage`, `CategoryPill`, `CategoryBar`, `TvkFlagBadge`, `TvkFlagStripe`, `SwipeTutorialOverlay`, `AdBanner`, `AboutSheet`, `SettingsSheet`, `StoryShareCard`, `ShareStorySheet`, `StoryReportSheet`, `OfficialSourceLinks`, `AppSettingsScope`, status views. |
| `lib/utils/tamil_time.dart` | Tamil relative time ("3 மணி நேரத்திற்கு முன்") and IST dates. |
| `assets/fonts/NotoSansTamil-*.ttf` | Noto Sans Tamil 400/500/600/700 + `OFL.txt` licence. |
| `assets/images/tvk_flag.png` | Official TVK flag artwork (CC0, Wikimedia Commons `File:Tamilaga Vettri Kazhagam (TVK) Flag.png`) used for the title badge and About sheet. |
| `assets/images/app_icon*.png` | App icon built from the supplied Vijay + TVK flag artwork: full square icon, red gradient background and transparent adaptive foreground (plus `play_store_icon_512.png` for the Play listing later). |
| `assets/images/splash_*.png` | Native splash images and the tight medallion used by the animated in-app splash. |
| `design/icon_source.webp` | Original artwork the app icon and splash medallion were composed from. |
| `test/` | Unit + widget tests (feed/cache fallback, date/time, labels, cards, disclaimer, splash/startup gate, review, saved stories, share-card PNG export, settings/dark mode/data saver, story reports). |
| `env.example` | Template for `SUPABASE_URL` / `SUPABASE_ANON_KEY`. |

### Tamil UI labels

Filters: `அனைத்தும்`, `விஜய் – அரசியல்`, `தவெக கட்சிச் செய்திகள்`, `நிர்வாகிகள்`,
`தவெக உறுப்பினர்கள்`, `மாநாடுகள் & கூட்டங்கள்`, `அரசியல் எதிர்வினைகள்`, `சர்ச்சைகள்`,
`முக்கிய அறிவிப்புகள்`.

The English DB keys live in `NewsCategories` and match the Supabase `CHECK`
constraint exactly (note the en dash `–` U+2013 in `Vijay – Political Updates`).

**Disclaimer** (About sheet + article detail screen):

> இது ஒரு சுயேச்சையான செய்தித் தொகுப்பாளர். தமிழக வெற்றிக் கழகத்துடனோ (தவெக) அதன் அமைப்புகளுடனோ இதற்கு எந்தத் தொடர்பும் இல்லை.

Open it with the ⓘ button in the app bar ("செயலி பற்றி").

> **Fonts:** Noto Sans Tamil covers Tamil + digits only. Latin text (the
> "TVK Daily News" brand, publisher names such as "Dailyhunt") is rendered with the
> system fallback font automatically.

---

## 1. Run it

Prerequisites: Flutter 3.38+ (Dart 3.10+), Android SDK, JDK 17.

```bash
cd app
flutter pub get

flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-or-publishable-key>
```

Or copy `env.example` to `env.json` (ignored by git) and use
`flutter run --dart-define-from-file=env.json`.

- Use the Supabase **anon / publishable** key, never the `service_role` key.
  RLS allows public `SELECT` only.
- Without the two values, the app shows a Tamil setup screen with the build command.
- No Firebase or AdMob setup is needed to run: Firebase disables itself when
  `google-services.json` is absent. AdMob uses the real TVK Daily News IDs — for local
  development without real ads, temporarily switch to Google's test IDs (see §4).

### Build an APK

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-or-publishable-key>
```

Output: `app/build/app/outputs/flutter-apk/app-release.apk`.

### Build the signed Google Play bundle (AAB)

The upload keystore lives at `app/android/app/upload-keystore.jks` and its passwords in
`app/android/key.properties` (both git-ignored; see `app/android/key.properties.example`).
`app/android/app/build.gradle.kts` signs release builds with it, and falls back to the debug
key only when `key.properties` is missing (so a fresh clone still runs `flutter run --release`
— never publish an AAB built that way).

```bash
# from the repo root: checks keys, refuses Google TEST AdMob IDs, runs analyze + tests
scripts/build_play_release.sh
# output: app/build/app/outputs/bundle/release/app-release.aab
```

Store art (icon, feature graphic, framed 1080×1920 screenshots) and the listing copy,
privacy policy and Play Console checklist are in [`docs/PLAY_STORE_RELEASE.md`](../docs/PLAY_STORE_RELEASE.md).
Screenshot builds can hide the banner with `--dart-define=SHOW_BANNER_ADS=false`.

---

## 2. How the app behaves

1. **Feed** — fetches the newest 20 rows from `news_cards` ordered by
   `published_at desc` (optionally filtered by category). Each card is
   self-contained: the article's own image (when present), Tamil category pill,
   relative time, bold Tamil headline, the **complete** Tamil summary and the
   source + IST date. Nothing opens an external browser; everything is read
   inside the app.
2. **Swipe** — swipe left/right to move between cards. Because summaries are
   5–6 Tamil lines (250–690 characters), long cards scroll vertically inside
   the card while horizontal gestures page between stories.
3. **First-run tutorial** — on the first launch that has at least two cards, an
   animated coach arrow glides left over a dimmed feed with
   "இடதுபுறம் ஸ்வைப் செய்யவும் / அடுத்த செய்தியைப் படிக்க" and a `புரிந்தது`
   button. Tapping anywhere or the button closes it; swiping left closes it and
   advances to the next card. It is shown once per install and stored as
   `tvk_news_swipe_tutorial_seen_v1` in `shared_preferences`.
4. **Categories** — 9 chips; switching category reloads from Supabase and resets
   to the first card. Each feed is cached separately.
5. **Offline** — a network/API failure falls back to the cached feed and shows
   the notice "இணைய இணைப்பு இல்லை — சேமித்த செய்திகள் காட்டப்படுகின்றன".
   The cache holds the latest 20 cards per feed in `shared_preferences`.
6. **Images** — never bundled or invented. Cards with `image_url = null` have no
   image area. A broken image URL falls back to a branded placeholder.
7. **Refresh** — use the refresh icon in the app bar. If a category has no
   cards, a Tamil empty state is shown.
8. **About** — the ⓘ icon opens the Tamil disclaimer and explains how stories
   and AI summaries are produced.
9. **Saved stories ("சேமித்தவை")** — the bookmark icon on each feed card or in
   the article app bar saves/removes the full story on the device. The bookmarks
   button at the left of the home app bar (with a count badge) opens the saved
   list, where stories can be read offline, removed with undo, and stay
   available even after the pipeline deletes them from Supabase after 7 days.
   Up to 200 stories are kept (`tvk_news_saved_v1`).
10. **Share as a Tamil image card** — the share icon on a feed card or article
    page opens a preview of a branded 1080×1350 PNG (TVK flag header, category,
    headline, summary, source/date, flag ribbon) and hands the image plus a
    Tamil caption (`share_plus`) to WhatsApp, Status, Instagram, etc. The image
    always uses the light TVK palette and has no network images, so export is
    fast and reliable even in data-saver/dark mode.
11. **Reader settings** — the tune icon at the right of the category chips opens
    "அமைப்புகள்": text size (`சிறியது`, `சாதாரணம்`, `பெரியது`, `மிகப் பெரியது`
    = 0.9×–1.3× on top of the system font scale), dark mode (warm dark theme),
    and data saver ("உரை மட்டும் முறை"), which skips every article image in
    the feed, article page and saved list. Changes apply live and persist on
    the device (`tvk_news_settings_*_v1`); the splash always stays red.
12. **In-app review** — once the app has been opened on 3 different days and 8
   stories have been read, the app asks Google Play (In-App Review API) to show
   its native bottom card with 1–5 stars + optional comment, so the rating is
   saved without leaving the app. It is never triggered from a button and never
   asks pre-prompt questions (Play guideline); locally limited to once every
   30 days (Play does not tell the app whether a review was actually submitted,
   so the cooldown applies either way; Play's quota hides the card if the user
   already reviewed). Google Play only shows the card when the app was installed from the
   Play Store (internal testing track or production) — on a sideloaded APK the
   request completes silently. No Play listing/package registration = no card
   yet; this activates automatically once the app is published to a Play track.
13. **App icon & animated splash** — the launcher icon is a circular medallion
    (Vijay + TVK flag with a golden ring) on a red gradient, with an Android
    adaptive icon (background + foreground layers, safe-zone compliant). On
    launch, Android shows the native splash (same red `#B0111E` and the same
    175dp medallion centred on screen, including Android 12+'s system splash).
    The Flutter `SplashScreen` takes over on that exact first frame, then:
    a warm glow and twinkling golden sparkles fade in, the two grey elephants
    from the party flag stride in from the left and right edges, and the medallion
    pops and glides up while the elephants rear up from a forward lean into the
    exact flag pose (both front legs bent and lifted, trunks raised in salute);
    `TVK Daily News` (yellow + white) rises in, followed by `தவெக செய்திகள்` and
    the red–yellow–red flag ribbon. The finite ~2.4s
    animation runs while `AppBootstrap` initialises Supabase/Firebase/AdMob
    behind it; the feed mounts underneath, then the splash zoom-fades away
    (420 ms). With Android's "Remove animations" setting the splash jumps
    straight to its final frame.

### App icon & splash regeneration

Both are generated from `assets/images/` with dev-only tools (already run; the
generated Android resources are committed, so a normal build needs nothing):

```bash
cd app
dart run flutter_launcher_icons          # mipmap-*/ic_launcher.png + mipmap-anydpi-v26 adaptive icon
dart run flutter_native_splash:create    # launch backgrounds + Android 12+ splash styles/resources
```

- Icon config (`flutter_launcher_icons`) and splash config (`flutter_native_splash`)
  live at the bottom of `pubspec.yaml`. Native splash colour `#B0111E` must stay
  in sync with `SplashScreen.background` so the hand-off is seamless.
- The medallion is sized so the marked circle is 175dp in all three places:
  Android 12+ native splash (700/1152 of 288dp), pre-12 native splash
  (700/768 of 192dp) and the Flutter splash (700/720 of 180dp).
- Source artwork for the medallion: the supplied `tvkappicon` image
  (`design/icon_source.webp`). The icon reaches the phone after reinstall;
  uninstall/relaunch the launcher or restart the phone if the old icon is cached.
- Splash elephants: `assets/images/flag_elephant.png` is extracted from the flag
  artwork `assets/images/tvk_flag.png` by `python3 design/extract_flag_elephant.py`
  (needs Pillow) — the left flag elephant is cut out of the yellow band with clean
  alpha, and the right one is mirrored at runtime. Re-run the script only if the
  flag artwork changes.

### Analytics events (Firebase Analytics, when configured)

| Event | When | Parameters |
| --- | --- | --- |
| `card_viewed` | A card becomes visible (first card, page change, deep link) | `article_id`, `category`, `source_name` |
| `article_opened` | The full-screen in-app article view opens (notification tap) | `article_id`, `category`, `source_name` |

---

## 3. Firebase (optional — add later)

The app is already wired for FCM + Analytics; it simply stays off until
Firebase is configured.

1. Create a project in the [Firebase Console](https://console.firebase.google.com).
2. Add an **Android app** with package name **`com.tvknews.tvk_news`**
   (must match `applicationId` in `android/app/build.gradle.kts`).
3. Download `google-services.json` and place it at
   `app/android/app/google-services.json`.
4. Rebuild the app (`flutter run ...`). No Dart code changes are needed:
   - `app/android/app/build.gradle.kts` applies the Google Services plugin only
     when `google-services.json` exists.
   - On startup the app asks for notification permission (Android 13+), subscribes
     to topic **`tvk_news`**, and listens for notification taps.
   - `MainActivity.kt` creates the **`tvk_news`** notification channel (high
     importance) used by the pipeline's FCM messages.
5. On the pipeline side, add the `FIREBASE_SERVICE_ACCOUNT_JSON` GitHub secret
   (see `docs/SETUP.md`). The next run sends one notification for the newest card
   to topic `tvk_news` with `data: {"article_id": "<uuid>"}`.
6. Tapping the notification opens the app and shows that card in the in-app
   article view (fetched by `article_id`, with cache fallback if offline).
   While the app is open, a SnackBar "புதிய செய்தி வந்துள்ளது" with a `படிக்க`
   action appears.

> `google-services.json` contains project identifiers, not secrets, and is safe
> to keep out of git if you prefer. Never commit a service-account JSON.

---

## 4. AdMob

The app now uses the real **TVK Daily News** AdMob IDs:

| Where | Value |
| --- | --- |
| `lib/config/app_config.dart` → `admobAndroidAppId` | `ca-app-pub-6011745360835714~3165865445` |
| `lib/config/app_config.dart` → `admobAndroidBannerUnitId` | `ca-app-pub-6011745360835714/3663403941` |
| `android/app/src/main/AndroidManifest.xml` → `com.google.android.gms.ads.APPLICATION_ID` meta-data | `ca-app-pub-6011745360835714~3165865445` |
| `docs/app-ads.txt` (served at GitHub Pages root as `/app-ads.txt`) | `google.com, pub-6011745360835714, DIRECT, f08c47fec0942fa0` |

> Do **not** tap your own live banner on a test device — that can get the AdMob account
> flagged for invalid traffic. Register the phone as a test device in AdMob (or temporarily
> switch both files to Google's test IDs `ca-app-pub-3940256099942544~3347511713` /
> `ca-app-pub-3940256099942544/6300978111`) during development.

The banner sits in `bottomNavigationBar` on `HomeScreen`, `CardDetailScreen`
(so it is also shown on the page opened from a notification tap) and
`SavedStoriesScreen`, collapses to zero height when it fails to load, and uses a
320×50 size. Set `AppConfig.showBannerAds = false` (or build with
`--dart-define=SHOW_BANNER_ADS=false`) to hide the banner, e.g. for store screenshots.
`scripts/build_play_release.sh` refuses to build if the Google test IDs are still configured.

---

## 5. Tests & static checks

```bash
cd app
flutter analyze
flutter test
```

---

## 6. Permissions & Android details

- `INTERNET` — Supabase requests and article images (skipped in data-saver mode).
- `POST_NOTIFICATIONS` — Android 13+ notification permission prompt.
- Share sheet: `share_plus` needs no extra permission on Android; the PNG is
  passed to the system chooser as `image/png` (`tvk_daily_news_<id>.png`).
- Package: `com.tvknews.tvk_news`; min SDK 24; portrait orientation.
- App name: **TVK Daily News** (launcher label, app bar, splash, About sheet,
  notification channel display name; package ID stays `com.tvknews.tvk_news`
  and the channel ID stays `tvk_news`).
- Notification channel: `tvk_news` ("TVK Daily News", high importance, vibration).
- Launcher icon: adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`) with the
  red gradient background and medallion foreground; legacy PNG icons for older
  launchers. Native splash resources live in `res/drawable-*/` and
  `res/values-v31/styles.xml` (`android:windowSplashScreenBackground` /
  `AnimatedIcon`).
