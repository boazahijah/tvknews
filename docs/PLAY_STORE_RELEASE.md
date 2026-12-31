# Phase 3 — Google Play release runbook

Everything needed to publish **Arasiyal Seithi** (`com.tvknews.tvk_news`) on Google Play.
Items marked **ACTION REQUIRED** need you (AdMob IDs, Supabase SQL, Play Console, GitHub Pages).

---

## 1. What is already prepared

| Item | Status | Where |
| --- | --- | --- |
| App name / package / version | `Arasiyal Seithi`, `com.tvknews.tvk_news`, `1.0.2+3` | `app/pubspec.yaml` |
| Upload keystore + credentials | Generated locally (git-ignored) | `app/android/app/upload-keystore.jks`, `app/android/key.properties` |
| Release signing in Gradle | Configured; debug-key fallback only when `key.properties` is absent | `app/android/app/build.gradle.kts` |
| Signed AAB build script | Ready (refuses TEST AdMob IDs) | `scripts/build_play_release.sh` |
| 512 px Play icon | Ready | `app/store/listing/icon_512.png` |
| Feature graphic 1024×500 | Ready | `app/store/listing/feature_graphic_1024x500.png` |
| Store screenshots 1080×1920 | Generated from real app captures | `app/store/listing/screenshots/` |
| Store listing copy (Tamil + English) | Ready below | this file |
| Privacy policy | Ready, contact `sisuengine@gmail.com`; needs GitHub Pages enabled | `docs/privacy.html` |
| In-app "தவறு தெரிவிக்க" report | Code done (`story_reports`, insert-only); **ACTION REQUIRED**: run the new SQL in Supabase | `app/lib/widgets/story_report_sheet.dart`, `docs/supabase_schema.sql` |
| Real AdMob IDs | Configured: App ID `ca-app-pub-6011745360835714~3165865445`, Banner `ca-app-pub-6011745360835714/3663403941` | `app/lib/config/app_config.dart`, `app/android/app/src/main/AndroidManifest.xml` |
| `app-ads.txt` | Ready (`pub-6011745360835714`) — live at domain root `https://boazahijah.github.io/app-ads.txt` (repo `boazahijah/boazahijah.github.io`) | `docs/app-ads.txt` (mirror) |
| Play Console app + upload | **ACTION REQUIRED** | Play Console (see §7) |

> Keep `app/android/app/upload-keystore.jks` and `app/android/key.properties` backed up
> privately (password manager / encrypted drive). They are git-ignored and must never be
> committed. If the upload key is lost, it can be reset in Play Console (Play App Signing),
> but keeping a backup saves time.

Upload certificate (verify a built AAB/APK matches this):
`SHA-256 BF:2B:BA:E1:DD:DD:8C:5C:56:B2:68:12:B6:C7:13:A1:3F:2D:5B:19:1C:66:EB:BB:55:4E:54:68:93:68:C0:16`
· alias `tvk-upload` · `CN=TVK Daily News, O=TVK Daily News, L=Chennai, ST=Tamil Nadu, IN`
(the upload keystore and its certificate identity are unchanged from the initial setup and are
not shown to users — the app title/icon are now `Arasiyal Seithi` and the illustrated app mark).
The 6 store screenshots are captured from the `1.0.2` release APK signed with this upload key
(banner hidden via `--dart-define=SHOW_BANNER_ADS=false`).

---

## 2. Real AdMob IDs — configured

The real AdMob account for Arasiyal Seithi is wired in:

| Item | Value | Where |
| --- | --- | --- |
| AdMob App ID | `ca-app-pub-6011745360835714~3165865445` | `AndroidManifest.xml` + `app_config.dart` |
| Banner unit ID (320×50) | `ca-app-pub-6011745360835714/3663403941` | `app_config.dart` |
| Publisher / `app-ads.txt` | `pub-6011745360835714` | `https://boazahijah.github.io/app-ads.txt` (domain root, repo `boazahijah/boazahijah.github.io`; mirror in `docs/app-ads.txt`) |

AdMob reads the developer website from the Play listing, takes its **domain** and fetches
`https://<domain>/app-ads.txt` at the root — NOT a sub-path. So the file must live at
`https://boazahijah.github.io/app-ads.txt` (hosted by the GitHub user-site repo
`boazahijah/boazahijah.github.io`, branch `master` → GitHub Pages root), while
`https://boazahijah.github.io/tvknews/app-ads.txt` is only a mirror. In Play Console add the
developer website `https://boazahijah.github.io/tvknews/` (serves `docs/index.html`; domain =
`boazahijah.github.io`), then in AdMob tap **Check app-ads.txt for updates**. In AdMob, link
the app to the Play listing once it exists (**App settings → App store → Google Play**).

> Do **not** tap your own live banner on a test device — that risks the AdMob account being
> flagged for invalid traffic. Register test devices in AdMob → **Privacy & messaging → Ads**
> or temporarily build with Google's test IDs (`ca-app-pub-3940256099942544…`);
> `scripts/build_play_release.sh` refuses to build while test IDs are configured.

---

## 3. Build the signed release bundle

```bash
# from the repo root
scripts/build_play_release.sh
# or skip tests for a re-build
scripts/build_play_release.sh --skip-tests
```

The script:

1. checks `app/env.json`, `app/android/key.properties` and the upload keystore exist;
2. refuses to build while the Google AdMob **test** IDs are still configured;
3. runs `flutter analyze` and `flutter test`;
4. builds `app/build/app/outputs/bundle/release/app-release.aab` signed with the upload key
   and prints the certificate Owner.

Manual equivalent:
```bash
cd app
flutter build appbundle --release --dart-define-from-file=env.json
```

Screenshot builds hide the banner with `--dart-define=SHOW_BANNER_ADS=false` (never use
that define for the Play bundle).

---

## 4. Store listing — Tamil (recommended default language: Tamil `ta-IN`)

**App name (≤30):**
`Arasiyal Seithi`

**Short description (≤80):**
`தவெக மற்றும் விஜய்யின் அரசியல் செய்திகள் - தமிழில், விரைவாக, இலவசமாக.`

**Full description (≤4000):**
```text
Arasiyal Seithi — தமிழில் தவெக மற்றும் விஜய் செய்திகள்

தமிழக வெற்றிக் கழகம் (தவெக) மற்றும் விஜய்யின் அரசியல் பயணம் தொடர்பான செய்திகளை ஒரே இடத்தில், தமிழில், விரைவாகப் படிக்க ஒரு தனித்துவமான செய்திச் செயலி.

அரசு/கட்சி தொடர்பு பற்றிய முக்கிய அறிவிப்பு:
Arasiyal Seithi ஒரு தனியார், சுயேச்சையான செய்தித் தொகுப்பாளர் செயலி. இது தமிழ்நாடு அரசு, இந்திய அரசு, எந்த அரசு அமைப்பையும் அல்லது தமிழக வெற்றிக் கழகத்தையும் (தவெக) பிரதிநிதித்துவப்படுத்தவில்லை; அவற்றுடன் எந்த அதிகாரப்பூர்வத் தொடர்பும் இல்லை. இச்செயலியின் பெயரும் சின்னமும் தனியானவை; எந்த அரசியல் கட்சியின் அதிகாரப்பூர்வப் பெயரோ சின்னமோ அல்ல. இச்செயலியில் காட்டப்படும் அரசு தொடர்பான தகவல்கள் பிற செய்தி ஊடகங்களின் அறிக்கைகளிலிருந்து மட்டுமே எடுக்கப்பட்டவை.

அரசு தகவல்களுக்கான அதிகாரப்பூர்வ ஆதாரங்கள்:
செய்திகளில் உள்ள அரசு தொடர்பான தகவல்களை கீழே உள்ள அதிகாரப்பூர்வ அரசு இணையதளங்களில் சரிபார்க்கவும்:
• இந்திய அரசு: https://www.india.gov.in/
• செய்தி மக்கள் தொடர்பு அமைச்சகம் (PIB): https://pib.gov.in/
• இந்தியத் தேர்தல் ஆணையம்: https://www.eci.gov.in/
• MyGov: https://www.mygov.in/
• மின்னணு மற்றும் தகவல் தொழில்நுட்ப அமைச்சகம் (MeitY): https://www.meity.gov.in/
ஒவ்வொரு செய்தி பக்கத்திலும் அதன் மூலச் செய்தி இணைப்பு (மூலச் செய்தியைத் திற) மற்றும் இந்த அதிகாரப்பூர்வ ஆதார இணைப்புகள் செயலிக்குள்ளேயே கொடுக்கப்பட்டுள்ளன.

முக்கிய அம்சங்கள்:
• ஸ்வைப் செய்து படிக்கும் கார்டு வடிவம்: தலைப்பு, முழுச் செய்திச் சுருக்கம், மூலம் — அனைத்தும் செயலிக்குள்ளேயே படிக்கலாம்.
• 8 தமிழ் வகைப்பாடுகள்: விஜய் – அரசியல், தவெக கட்சிச் செய்திகள், நிர்வாகிகள், தவெக உறுப்பினர்கள், மாநாடுகள் & கூட்டங்கள், அரசியல் எதிர்வினைகள், சர்ச்சைகள், முக்கிய அறிவிப்புகள்.
• சேமித்தவை: விருப்பமான செய்திகளைச் சேமித்து, இணையம் இல்லாத போதும் படிக்கலாம்.
• படமாகப் பகிர்வு: செய்தியை அழகான தமிழ் படக்கார்டாக மாற்றி வாட்ஸ்அப், ஸ்டேட்டஸ், இன்ஸ்டாகிராம் என எங்கும் பகிரலாம்.
• இருள் பயன்முறை: கண்களுக்கு வசதியான இருண்ட தோற்றம்.
• எழுத்து அளவு: சிறியது முதல் மிகப் பெரியது வரை உங்களுக்கு வசதியான அளவைத் தேர்ந்தெடுக்கலாம்.
• டேட்டா சேவர் (உரை மட்டும்): படங்களை ஏற்றாமல் உரை மட்டும் படித்து மொபைல் டேட்டாவைச் சேமிக்கலாம்.
• புதிய செய்தி அறிவிப்புகள்: முக்கியமான புதிய செய்திகள் வந்தால் உடனே அறிவிப்பு.
• கணக்கு தேவையில்லை; முற்றிலும் இலவசம்.

செய்திகள் எங்கிருந்து வருகின்றன?
பல்வேறு ஊடகங்களின் பொதுவான செய்தி ஊட்டங்களிலிருந்து தவெக மற்றும் விஜய் தொடர்பான செய்திகள் மட்டும் தானியங்கி முறையில் சேகரிக்கப்படுகின்றன. ஒவ்வொரு செய்தியும் அதன் மூல ஊடகத்தின் பெயர் மற்றும் மூலச் செய்தி இணைப்புடன் காட்டப்படுகிறது. செய்திகளின் உரிமை அந்தந்த ஊடகங்களுக்கே சொந்தம். செய்தித் தலைப்பும் சுருக்கமும் AI உதவியுடன் தமிழில் உருவாக்கப்படுகின்றன; தவறுகள் ஏற்படலாம்.

முக்கியக் குறிப்பு:
முக்கியத் தகவல்களை அசல் செய்தியுடனும் மேலே உள்ள அதிகாரப்பூர்வ அரசு ஆதாரங்களுடனும் ஒப்பிட்டுச் சரிபார்க்கவும்.

மின்னஞ்சல்: sisuengine@gmail.com
```

**Release name (≤50):**
`1.0.2 - Independent branding update`

**What's new — Tamil `ta-IN` (≤500):**
```text
புதுப்பிப்பு — Arasiyal Seithi
• புதிய சுயேச்சையான பெயர் & புதிய விளக்கப்பட சின்னம்
• ஸ்வைப் செய்து படிக்கும் தமிழ் செய்திக் கார்டுகள்
• 8 தமிழ் வகைப்பாடுகள்
• மூலச் செய்தி & அதிகாரப்பூர்வ அரசு ஆதார இணைப்புகள்
• சேமித்த செய்திகள், படமாகப் பகிர்வு, இருள் பயன்முறை, டேட்டா சேவர்
```

**What's new — English `en-US` (optional second language, ≤500):**
```text
Update — Arasiyal Seithi
• New independent name and illustrated icon
• Swipeable Tamil news cards
• 8 Tamil categories
• Original source & official government source links
• Saved stories, share as image card, dark mode, data saver
```

---

## 5. Store listing — English (optional second language)

**Short description (≤80):**
`TVK and Vijay political news in Tamil - fast, swipeable and free.`

**Full description (≤4000):**
```text
Arasiyal Seithi — TVK & Vijay political news, in Tamil

A dedicated Tamil news app for followers of Tamilaga Vettri Kazhagam (TVK) and Vijay's political journey. All stories are read inside the app, with a link to the original source on every article.

Important notice — no government or party affiliation:
Arasiyal Seithi is an independent, private news aggregator. It is not affiliated with, endorsed by, or representing the Government of Tamil Nadu, the Government of India, any government body, or Tamilaga Vettri Kazhagam (TVK). The app's name and icon are independent; they are not the official name or emblem of any political party or government body. Any government-related information shown in the app comes only from reports published by third-party news media.

Official sources for government information:
You can verify government-related information shown in stories on these official government websites:
• Government of India: https://www.india.gov.in/
• Press Information Bureau (PIB): https://pib.gov.in/
• Election Commission of India: https://www.eci.gov.in/
• MyGov: https://www.mygov.in/
• Ministry of Electronics & IT (MeitY): https://www.meity.gov.in/
Every article screen also includes the original source link (Open original story) and these official source links.

Highlights:
• Swipeable news cards: headline, full Tamil summary and source on every card.
• 8 Tamil categories: Vijay – Political Updates, TVK Party News, Office Bearers, TVK Members, Events & Meetings, Political Reactions, Controversies, Important Announcements.
• Saved stories: bookmark stories and read them offline, even when there is no internet.
• Share as a Tamil image card: turn any story into a branded image for WhatsApp, Status or Instagram.
• Dark mode and reader text sizes: comfortable reading day or night.
• Data saver (text-only) mode: skip article images to save mobile data.
• Push notifications for important new stories.
• No account needed. Free.

Where the news comes from
Stories are collected automatically from public news feeds and filtered to TVK and Vijay political coverage. Every story is shown with its original publisher name and original source link. Article rights belong to the original publishers. Headlines and summaries are generated in Tamil with AI help and may contain errors.

Important note
Please verify important details with the original reporting and the official government sources listed above.

Contact: sisuengine@gmail.com
```

---

## 6. Graphics to upload

| Play Console slot | File | Spec |
| --- | --- | --- |
| App icon | `app/store/listing/icon_512.png` | 512×512 PNG, 32-bit |
| Feature graphic | `app/store/listing/feature_graphic_1024x500.png` | 1024×500 PNG (no alpha) |
| Phone screenshots | `app/store/listing/screenshots/phone_*.png` | 1080×1920 (9:16), at least 2 (4–8 recommended) |

Regenerate art after UI changes:
```bash
# app icon + adaptive layers + splash images (from design/icon_source.png)
python3 app/design/make_app_icon.py
# Android launcher icons + native splash resources
cd app && dart run flutter_launcher_icons && dart run flutter_native_splash:create && cd ..
# Play listing icon, feature graphic and framed screenshots
python3 app/design/make_store_graphics.py
```
Screenshots are composed from raw app captures in `app/store/screenshots/raw/`
(`01_home.png` … `06_article.png`, taken from the `1.0.2` build with
`--dart-define=SHOW_BANNER_ADS=false`). The branding in the icon, feature graphic, app bar,
splash and share-card header is the neutral `Arasiyal Seithi` name and the supplied portrait
illustration (`app/design/icon_source.png`, watermark removed). The old TVK flag
badge/ribbons, elephant sprites and medallion are gone. Note: the illustration depicts a
political figure on red/yellow (party) colours, so Play may still flag it under the
Impersonation policy; if rejected, replace `app/design/icon_source.png` with a neutral mark and
re-run the commands above. Screenshots still show news story photos (which may include Vijay)
because those are editorial article content, not app branding.

---

## 7. Play Console setup checklist (ACTION REQUIRED)

You need a Google Play developer account (<https://play.google.com/console>) and the app
created with package name `com.tvknews.tvk_news`.

1. **Create app**: name `Arasiyal Seithi`, default language `Tamil (India) – ta-IN`, type
   *App*, *Free*. If the app entry already exists from the earlier `1.0.1` uploads, keep the
   package `com.tvknews.tvk_news` and only update the **store listing app name** to
   `Arasiyal Seithi` (see §11) — do not create a new app.
2. **App content** (left menu → Policy → App content):
   - **Privacy policy**: paste the GitHub Pages URL of `docs/privacy.html` (section 8).
   - **Ads**: *Yes, my app contains ads* (AdMob banner).
   - **App access**: *All functionality is available without special access* (no login).
   - **Content rating**: complete the IARC questionnaire → no violence, sex, drugs, gambling or
     user-generated content; expect *Everyone / 3+*.
   - **Target audience**: choose the adult/general audience option (not "children"); news and
     politics are not designed for children. Confirm the "not designed for children" box.
   - **Data safety**: see §7.1 below.
   - **News app declaration**: declare that this is a news app; the listing, About sheet and
     disclaimer make clear it is an independent aggregator with sources attributed.
   - **AI-generated content**: the app shows AI-assisted Tamil summaries. If Play asks,
     declare that AI is used for summaries. Recommendation: add a simple in-app "report this
     summary" path before launch (see §9).
   - **Government app / government affiliation**: *No* — the app is an independent, private news
     aggregator; it does not represent any government entity or political party. **COVID/health/financial
     features**: *No*.
   - **Government information source links (Misleading Claims policy)**: the full description in §4
     lists official `gov.in` sources (india.gov.in, pib.gov.in, eci.gov.in, mygov.in, meity.gov.in) and a
     clear non-affiliation disclaimer; the app itself shows the original article link and the same
     official links on every article screen and in the About sheet. Keep all of this in place.
3. **Store presence → Main store listing**: paste title, short and full descriptions from
   §4; upload icon, feature graphic and screenshots from §6.
4. **Store settings → App category**: *News & Magazines*; tags: News, Politics.
5. **Contact details**: contact email and developer name (shown publicly on Play).
6. **Release → Testing → Internal testing (recommended first)**: upload the signed AAB, add
   your own email as tester, install from the Play link and verify:
   - fresh install from Play, Feed loads, notifications prompt, push arrives;
   - real AdMob banner loads;
   - In-App Review card appears after 3 days + 8 stories (Play-installed build only);
   - splash, icon, name, saved stories, share-as-image, dark mode, text sizes, data saver,
     and "தவறு தெரிவிக்க" on an article (sends a row to `story_reports`).
7. **Production → Create release**: upload `app-release.aab`, use release name `1.0.2 - Independent branding update` and paste the "What's new" notes from §4, review the
   pre-launch report, then roll out (staged 10–20% first if preferred).
8. **User feedback / crash**: Play Console → Vitals; keep an eye on ANRs/crashes.

### 7.1 Data safety answers (draft — verify against final SDK setup)

| Section | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** |
| Data types collected | **App activity → App interactions** (Firebase Analytics events `card_viewed`, `article_opened`); **Device or other IDs** (FCM token, Firebase app-instance ID, AdMob advertising ID) |
| Are these shared with third parties? | **Yes** — Device or other IDs shared with Google AdMob / Firebase for advertising and analytics |
| Is all data encrypted in transit? | **Yes** |
| Is data required or optional? | App activity/device IDs: required for analytics/ads (not user-controllable); Saved stories/settings stay on-device and are not collected |
| Account creation | **No** — no account, so users can delete on-device data by uninstalling/clearing app data |
| Ads / data usage purpose | **Analytics** and **Advertising or marketing** |
| Data deletion request | No accounts; local data removed by uninstalling. Provide the contact email for privacy requests. |
| Problem reports ("தவறு தெரிவிக்க") | Anonymous insert into `story_reports` (article ID/headline/URL, reason key, optional note ≤500 chars). No PII, no account, no identifiers; used only to correct content. |

Keep this table in sync with `docs/privacy.html`. If you later add non-personalized ads or
remove Firebase Analytics, update both.

---

## 8. Privacy policy hosting

`docs/privacy.html` is a standalone page (Tamil + English). Recommended $0 hosting is
GitHub Pages for this public repository:

- App landing page: `https://boazahijah.github.io/tvknews/` (`docs/index.html`)
- Privacy policy URL: `https://boazahijah.github.io/tvknews/privacy.html` (`docs/privacy.html`)
- Root `app-ads.txt` for AdMob: `https://boazahijah.github.io/app-ads.txt` — hosted from the
  separate GitHub user-site repo `boazahijah/boazahijah.github.io` (branch `master`, root),
  because AdMob only crawls the domain root. Enter `https://boazahijah.github.io/tvknews/` as
  the developer website in the Play listing.
- Enable this repo's pages: GitHub repo → **Settings → Pages → Source: Deploy from a branch →
  Branch `main`, folder `/docs`** → Save. After a minute the URLs above serve `docs/`.
- The contact email is set to **sisuengine@gmail.com** in `docs/privacy.html`, the About
  sheet and the listing copy.

---

## 9. AI-content reporting ("தவறு தெரிவிக்க") — implemented

Google Play's **AI-Generated Content** policy expects apps that show AI-generated content to
offer an in-app way to report offensive or wrong AI content. This is now implemented:

- **App**: every article page has a **தவறு தெரிவிக்க** button below the disclaimer. The sheet
  asks for a reason (தலைப்பு/சுருக்கம் தவறு · படம்/மூலப் பெயர் தவறு · அவதூறு/பொருத்தமற்ற உள்ளடக்கம் ·
  வேறு ஏதாவது) and an optional note (≤500 chars), then inserts an anonymous row into
  `public.story_reports`. No name, email or device identifier is collected; failed sends show
  a Tamil retry message.
- **Database (ACTION REQUIRED once)**: the table + RLS are appended to
  `docs/supabase_schema.sql`. In **Supabase Dashboard → SQL Editor**, paste the whole file
  (safe to re-run) and click **Run**. Until this is done, reports fail gracefully with the
  retry message.
- **Reviewing reports**: Supabase Dashboard → Table Editor → `story_reports` (sorted by
  `created_at desc`), or
  `select created_at, reason, article_headline, details from public.story_reports order by created_at desc limit 50;`
  Anon can only INSERT; only the dashboard / `service_role` can read or delete.

---

## 10. If rejected for "Misleading Claims — Missing Source Link for Government Information"

This exact rejection was received for the first upload (issue area: **Full description**). Because the
app has no government affiliation, do **not** appeal with government-authorisation documents. Instead
ship the compliance update (introduced in `1.0.1+2` and retained in `1.0.2+3`):

1. **Push** the repo (`git push`) and rebuild the signed bundle with `scripts/build_play_release.sh`
   (`versionCode` 3 / `1.0.2+3`).
2. **Play Console → Store presence → Main store listing → Full description**: replace the text with the
   §4 copy (Tamil default language; English too if added) that starts with the government/party
   non-affiliation disclaimer and lists the official `.gov.in` source URLs. Save.
3. **Play Console → Policy → App content**: make sure the government-affiliation declaration is **No**.
4. **Release → Testing (or Production) → Create new release**: upload the new
   `app-release.aab` (`1.0.2+3`), add the "What's new" notes from §4, and **submit the app update** for
   review. There is no separate appeal needed when you are not claiming government affiliation.
5. What the update contains in-app: every article shows a tappable **மூலச் செய்தியைத் திற** link with
   the original URL, the disclaimer now names the Governments of Tamil Nadu/India and any government
   body, and both the article screen and the About sheet list the official government source links
   (`india.gov.in`, `pib.gov.in`, `eci.gov.in`, `mygov.in`, `meity.gov.in`).

---

## 11. If rejected for "Impersonation — Misleading Icon + Misleading Title"

This rejection was received for `1.0.1+2` (title `TVK Daily News`, Hi-res icon = Vijay photo +
TVK flag medallion). Google Play treats the party acronym `TVK` in the title and party
flag/emblem artwork in the icon as impersonating a political entity. The fix is shipped in
`1.0.2+3`:

1. **New neutral identity** — app title / launcher label `Arasiyal Seithi` (no party acronym, no
   political figure), tagline `தவெக மற்றும் விஜய் செய்திகள்` keeps the TVK/Vijay focus in the
   header, splash, share card and store description only. Icon: the user-supplied portrait
   illustration (`app/design/icon_source.png`, watermark removed; full-bleed adaptive
   background with transparent foreground), generated by `app/design/make_app_icon.py`. Note:
   because this illustration depicts a political figure on party colours, Google may treat it as
   a misleading icon again; the earlier neutral news-card mark can be restored by replacing
   `app/design/icon_source.png` and regenerating the assets.
2. **Full de-branding in the app** — the TVK flag badge, red–yellow–red flag ribbons, elephant
   sprites and old medallion splash were removed; `BrandMark` and the smooth red-to-gold
   `BrandAccentBar` replace them on home, article, saved, share card and About; the splash was
   rewritten; old assets `tvk_flag.png`, `flag_elephant.png`, `splash_medallion.png`,
   `design/icon_source.webp` and `design/extract_flag_elephant.py` were deleted (no party artwork
   remains bundled). News content, categories, headlines, summaries, article images, saved
   stories and settings are unchanged. Package `com.tvknews.tvk_news`, AdMob IDs, FCM
   topic/channel `tvk_news` and the upload keystore are unchanged.
3. **Store listing** — title `Arasiyal Seithi`; replace short/full descriptions (§4 Tamil,
   §5 English), which keep the TVK/Vijay topic and add the explicit line that the app's name and
   icon are independent, not the official name/emblem of any party or government.
   Replace icon (`icon_512.png`), feature graphic and all 6 screenshots (§6).
4. **Build & resubmit** — push the repo, run `scripts/build_play_release.sh` (versionCode 3,
   versionName 1.0.2), then in Play Console:
   - **Store presence → Main store listing**: update the app name to `Arasiyal Seithi`, replace
     the short/full descriptions, upload the new icon, feature graphic and screenshots for the
     default `ta-IN` listing (and the English translation if it exists), and save.
   - **Policy → App content**: government/party affiliation stays **No**.
   - **Release → Production → Create new release**: upload `app-release.aab`, use release name
     `1.0.2 - Independent branding update` and the "What's new" notes from §4, then submit the
     update.
   No appeal or government/party authorisation document is needed: the app no longer uses the
   party's acronym as its title or its flag/emblem as its icon.
5. Before submitting, open the store listing preview and confirm the new name/icon/feature
   graphic/screenshots are shown. If Play Console still shows the old title/icon, check that the
   `ta-IN` listing and every graphics slot were saved.

---

## 12. Post-launch checklist

- [ ] `docs/supabase_schema.sql` re-run in Supabase SQL Editor (`story_reports` exists).
- [ ] GitHub Pages enabled for `/docs` and the privacy URL opens.
- [ ] Internal testing track install verified (including real ad banner + push).
- [ ] Production rollout approved.
- [ ] AdMob app linked to the Play listing, payments/tax info complete,
      `https://boazahijah.github.io/app-ads.txt` (domain root) and
      `https://boazahijah.github.io/tvknews/app-ads.txt` live, developer website
      `https://boazahijah.github.io/tvknews/` in the Play listing, and app verified in AdMob.
- [ ] Privacy policy URL live and linked in Play Console.
- [ ] Full description shows the government non-affiliation disclaimer + official `.gov.in` source
      URLs; app `1.0.2+3` (neutral `Arasiyal Seithi` title + illustrated icon + source links) is
      the build submitted for review.
- [ ] Store listing title, icon, feature graphic and screenshot UI headers show the
      `Arasiyal Seithi` branding and the supplied illustrated mark; no TVK flag, elephant,
      medallion or old party emblem in the icon, feature graphic, app header, splash or
      share-card header. (The icon illustration itself depicts a political figure on party
      colours by user choice — accepted risk of another Impersonation rejection.)
- [ ] GitHub secrets set: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `GEMINI_API_KEY`,
      `GEMINI_MODEL`, `FIREBASE_SERVICE_ACCOUNT_JSON` (all confirmed set on 2026-12-27).
- [ ] Keep `app/android/key.properties`, `upload-keystore.jks`, `env.json` and the Firebase
      service-account JSON backed up privately and never committed.
