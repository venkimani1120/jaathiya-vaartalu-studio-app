# Jaathiya Vaartalu – Reporter, Admin and Studio apps + E-paper Studio

Four apps, one backend. Each project has its own README with setup, configuration and build details:

- [API server](jaathiya-vaartalu-backend/README.md)
- [Web app](jaathiya-vaartalu-web/README.md)
- [Reporter app](jaathiya-vaartalu-reporter-mobile/README.md) · [Admin app](jaathiya-vaartalu-admin-mobile/README.md) · [Studio app](jaathiya-vaartalu-studio-mobile/README.md) (Android and iOS)


| Project | Who uses it | What it does | Tech |
|---|---|---|---|
| `jaathiya-vaartalu-reporter-mobile/` | Reporters | Sign up, log in, upload and edit own news cards (photos from gallery or camera), see review notes and daily quota | React Native (Expo), Android and iOS – `JV Reporter` |
| `jaathiya-vaartalu-admin-mobile/` | Editors, Admins | Review queue, approve / send back, edit any card, upload news, upload other papers (PDF or page photos) and pick their news for the feed, team accounts (admin) | React Native (Expo), Android and iOS – `JV Admin` |
| `jaathiya-vaartalu-studio-mobile/` | Editors, Admins | E-paper layout studio, editions and share links, upload news cuts | React Native (Expo), Android and iOS – `JV Studio` |
| `jaathiya-vaartalu-web/` | Everyone | One web app for every role. After sign-in it shows each person their own pages: reporters get My news, Approved (last 30 days) and the news card editor; editors and admins get the review queue, all news with filters and paging, e-paper editions and a link to the layout studio; admins also get Team accounts. Everyone gets My profile (photo, name, phone) and Change password | React + Vite, static site |

Shared by all of them:

| Part | What it does | Tech |
|---|---|---|
| `jaathiya-vaartalu-backend/` | REST API, JWT auth with roles, 50-cards-per-day limit, review workflow, e-paper storage and publishing. Also hosts the web app at `/app/` when it is built (the old `/reporter/` and `/desk/` addresses forward there) | Node.js, Express, MongoDB |
| `jaathiya-vaartalu-backend/public/epaper-studio.html` | Drag-and-drop page layout (matches the printed paper), merge pages, publish, share link, save as PDF. Also the public reader at `/epaper/<link>` | Plain HTML/JS, served by the API |
| `shared/` | States, districts and constituencies, copied into every project | Python scripts |

Each mobile app only lets in its own roles: a reporter signing in to the Admin or Studio app, or an editor signing in to the Reporter app, is told which app to use. The web app lets everyone in and picks the pages from the signed-in person's roles. The server still enforces every rule on its own.

**Several roles per member:** an admin can give a member more than one role (for example Admin and Editor) in Team accounts. A member can do everything any of their roles allows, except uploading other newspapers, which needs the Editor role: an admin without it does not see Upload newspaper. The highest role (Admin, then Editor, then Reporter) is the member's main role, which sets the source of the news they write. Accounts made before this get their one role as their list when the server starts.

The three mobile apps have different package ids (`com.jaathiyavaartalu.reporter`, `com.jaathiyavaartalu.desk`, `com.jaathiyavaartalu.studio`), so all of them can be installed on one phone. Builds made before the rename used `com.jaathiyavaarthalu.reporter`, `com.jaathiyavaarthalu.desk` and, for the old single app, `com.jaathiyavaarthalu.newsdesk`. The new builds do not update those apps; uninstall them once the team has moved over.

## Roles and rules (enforced on the server)

| Action | Reporter | Editor | Admin |
|---|---|---|---|
| Sign up | Yes (starts inactive) | – | – |
| Upload news card | Yes, max **50 per day** (resets at midnight IST) | Yes, no limit | Yes, no limit |
| Edit / delete a card | **Only own cards**, only before approval | Any card; delete any not in a published e-paper, one or many at once (tick boxes on News) | Same |
| See news | Own cards only | All, filter by constituency / district / section | Same |
| Approve / send back | – | Yes | Yes |
| Build, merge, publish e-paper | – | Yes | Yes |
| Approve accounts, change roles | – | – | Yes |

Every card has a **source**: `reporter`, `editor` or `admin` (the uploader's role when it was created) or `epaper` (imported from another paper). The server sets it and it never changes. Editors and admins filter by it in the news list, the Admin app and the studio.

Flow (e-paper news starts as `imported` and joins at `submitted` when added to the feed): `draft → submitted → approved` (or `rejected` with a note → reporter fixes → resubmits) `→ published` when placed in a published edition.

The limit uses an atomic per-day counter (`DailyQuota` with a unique index), so two uploads at the same moment can't sneak past 50.

JWT: 15-minute access token + refresh token, both tied to one server-side session. One signed-in device per user: signing in again (anywhere) ends the earlier session. The session ends after `SESSION_IDLE_MINUTES` (default 15) without any request, and on sign-out, where its tokens stop working at once. Changing the password, a user's role or deactivating them also ends it.

## API summary

```
POST /api/auth/signup | /login | /refresh | /logout     GET /api/auth/me
GET  /api/news?status=&source=&paper=&page=&constituency=&district=&section=&author=me&q=   POST /api/news   PATCH|DELETE /api/news/:id   POST /api/news/bulk-delete {ids} (editor, admin; up to 200, news in a published e-paper is kept)
GET  /api/news/counts?<same filters>  -> { counts: { reporter, editor, admin, epaper }, total }   (editor, admin)
POST /api/news/:id/review {action: approve|reject, note}      GET /api/news/quota/today
POST /api/uploads  (multipart "images", up to 10)  -> { urls }
GET|POST /api/epapers   GET|PUT /api/epapers/:id   POST /api/epapers/:id/publish   (editor, admin)
GET|POST /api/imports   GET|DELETE /api/imports/:id   POST /api/imports/:id/extract[?page=N]   POST /api/imports/:id/news {ids, action: add|delete}   GET /api/imports/publishers | /status   (members with the Editor role, including admins who also hold it; POST is multipart "file" = one PDF, or "pages" = page images)
GET  /api/users?pending=true   PATCH /api/users/:id {role, active}   (admin)
GET  /api/public/epapers/:slug   GET /api/public/epapers   GET /api/public/meta   (no login)
GET  /api/public/news?days=30&page=1  -> { items, more }   approved + published news, 200 per page, for the public website (no login)
GET  /studio  (layout studio)    GET /epaper/:slug  (public reader)
GET  /app/  (web app, when built)
```

## E-paper layouts

The studio reproduces the sample: the masthead is the e-paper header picture, the same one the news download uses, with the logo, the edition date, the place (its district or constituency), సంపుటి, సంచిక and the website (https://jaathiya-vaartalu-studio-app.onrender.com/, a link in the reader) written in, and an optional photo to its left. Then a "Published from…" band, సంపుటి / సంచిక / date / ఎడిటర్ / ప్రచురణ / పేజీలు / వెల strip, inner-page header with the page number and date bar, and the printer's imprint on the last page. The page uses the masthead picture's colours throughout: maroon for bands and headlines, gold for rules, highlights and the date bar, cream for the light strips. On an event's date (Independence Day, World Environment Day, Ugadi, Deepavali, …) the masthead picture (its event-coloured copy), a greeting strip, the bands and the inner-page headers take the event's colours. Festival dates come from Google's Indian holidays calendar (see the backend README). **Masthead and issue details → Header theme** can set **Plain** or another event. సంపుటి and సంచిక are worked out from the edition date, counted from registration on 17/12/2025: సంచిక is the day number (17/12/2025 is 1) and సంపుటి the running year (01 until 16/12/2026, then 02, …).

Edition types: **State, District, Constituency, Sports, Business**. Page layouts: Front page, Constituency/local, District, Sports, Business, Merged. Each story can use the red, blue-banner or boxed headline style (tap **Aa**). Highlights show as the pink deck. Tap **✎** on a placed story to set its role on the page (**Lead story**, which swaps it into the lead box; **Story**; **Brief**; or automatic), choose which photos show (up to 2, from this card or any other card), and change its headline, highlights and text, or add text from another card. These apply to that edition only; the news card is not changed. Tap **Adjust layout** on the page bar to size the boxes: the page shows every box outlined with its role and size, pink handles on each line between boxes and on each box's corner (its width and height together), and a row of **Arrangements** for this many stories (the auto choice is marked **Best fit**). Pick an arrangement, drag the handles to fine-tune (each change can be undone), then tap **Done adjusting**. Drag a story onto another box to swap them. This changes row heights and box widths (**Auto layout** on the page bar goes back to automatic sizes), drag the pink bar under a photo to make it taller or shorter, or its corner square to resize it both ways: a photo narrower than the box sits on the left or right with the text beside it. ✎ also sets the photo position (top, left or right), the headline size and alignment, a fixed text size and the number of text columns. The same sizes are on quick buttons that show when you hover over or tap a story: **H− / H+** (headline), **A− / A+** (text), the photo position (▀ top, ◧ left, ◨ right) and **‖** (text columns). Photos are never hidden automatically: when a box is too small the photo shrinks to its minimum and the text is cut, marked **Text cut**.

Editors can drag cards onto boxes (or tap a card, then tap a box on phones), drag stories between boxes to swap, drag page thumbnails to reorder, **Merge with next** to combine two pages, change a page's layout, and Auto-fill from the filtered news.

To change masthead text, the "Published from" line or the imprint, edit `BRAND` near the top of the studio script.

## Imported e-papers

Editors and admins can upload other papers' e-papers on the web app's **Imports** tab. They upload one PDF of the whole edition, or its page images in page order, and tag it with the paper, edition, date and (optionally) district. Each paper, edition and date can be imported once, and the same file can't be uploaded twice.

The server answers straight away and stores the pages in the background. Pages are never resized or recompressed, so later crops keep the original pixels. PDF pages are rendered to PNG by Cloudinary at `IMPORT_DPI` (default 200), so PDFs need `CLOUDINARY_URL`. Without it, only page images can be imported. On Cloudinary's free plan each file must be under 10 MB; for a PDF that limit applies to each page, as pages are uploaded one at a time. If the server restarts during an upload, the unfinished pages are marked failed: delete the import and upload it again.

**News extraction.** With `GEMINI_API_KEY` set (a free key from Google AI Studio; no card needed), the server reads every stored page with Gemini (`GEMINI_MODEL`, default `gemini-3.8-flash`). Each article becomes a news card with source **E-paper**, waiting in Review: headline, highlights, body, dateline, section, district and constituency (matched to the lists in `shared/locations.json`), plus its photos. The model's photo boxes are only roughly placed, so the exact ones come from the PDF itself: every photo is an image placed on the page (some layout tools slice photos into thin strips, which are joined back), read with `pdfjs-dist` when the page is stored. Each PDF photo goes to the story whose model photo box it overlaps, else to the smallest story box that holds it; photos in no story (masthead, ads) are left out. For scanned PDFs and page images, the model's boxes are snapped to the photo edges in the page pixels (`sharp`) instead. The article box is widened to include its photos. Pages stored before this get their PDF photo boxes on first use, through Cloudinary's signed download (plain PDF links are blocked on the free plan). The photos are cropped from the stored page at its original pixels, as PNG, on Cloudinary only; local storage keeps the boxes but no crops. Each card remembers its page and its box on that page. The review page shows the article as printed next to the extracted text, and the e-paper's page viewer outlines every article found. A headline already imported for the same date (from any paper or edition) is skipped and counted as a repeat, since district editions reprint state pages.

Pages are read one at a time, `EXTRACT_GAP_SECONDS` apart (default 8) to stay inside the free tier's per-minute limit. If the model is overloaded (503), out of free quota (429) or doesn't answer, the next model in `GEMINI_FALLBACK_MODELS` is tried (default `gemini-3.6-flash`, then `gemini-3.5-flash-lite`; a model Google no longer offers to your key is skipped); if all are busy, the page waits and is tried again later without counting as a failure. Other errors are tried 3 times before the page is marked failed. Progress is saved on each page, so reading carries on after a restart; on Render's free plan it pauses while the server sleeps. **Fix photo crops** re-fits the photo crops of news already read, without asking the model again; it only swaps photos the card still has from extraction. News read from a page waits on its import (status `imported`, **Not in feed**) and stays out of the news feed. On the import, tick the news worth using and **Add to news feed** (it then waits for review like any card), or **Delete** what isn't needed. Taking an e-paper card off the news feed sends it back to its import instead of deleting it. **Read again** (one page or the whole e-paper) replaces that page's news that is not in the feed, waiting for review or sent back, and keeps approved news. An import can't be deleted while any of its news is approved or published, because their photos are cut from its pages. On the free tier, Google may use what is sent to improve its products.

## States, districts and constituencies

`shared/locations.json` holds every assembly constituency in both states, grouped by district:

- **Andhra Pradesh:** 28 districts, 175 constituencies (current map from 1 Jan 2026, including Polavaram and Markapuram districts, Addanki and Kandukur moved to Prakasam, Gudur to Nellore, Railway Kodur to Tirupati, Rajampet to Kadapa).
- **Telangana:** 33 districts, 119 constituencies.

A few constituencies cross district lines (e.g. Pendurthi, Venkatagiri, Punganur, Raptadu, Manthani, Wardhannapet); each is listed under the district that holds most of it. Two names repeat across districts, so they carry the district in brackets: ప్రత్తిపాడు (కాకినాడ) and పోలవరం (ఏలూరు).

To change anything, edit `shared/build_locations.py`, run it, then run `python3 shared/sync_locations.py` to copy the data into the server, the three mobile apps, the web app and the studio.

The apps use a State → District → Constituency picker for sign-up, news cards and the review filter. The server fills in `state` automatically from the district, and `GET /api/news?state=` filters by it.

## Run locally

```bash
# 1. API
cd jaathiya-vaartalu-backend
cp .env.development.example .env.development   # fill in MONGODB_URI, JWT secrets
npm install
npm run create-admin          # creates the first admin from ADMIN_EMAIL / ADMIN_PASSWORD
npm run dev                   # development env, http://localhost:4000/studio

# 2. Web app (in its own terminal; it calls the local API through the Vite proxy)
cd jaathiya-vaartalu-web && npm install && npm run dev    # http://localhost:5173

# 3. Mobile apps (same steps for jaathiya-vaartalu-admin-mobile and jaathiya-vaartalu-studio-mobile)
cd jaathiya-vaartalu-reporter-mobile
./setup.sh                    # creates jv-mobile/ with matching Expo versions
cd jv-mobile && npx expo start   # scan the QR with Expo Go; it calls the API on this computer (port 4000)
```

### Local and production environments

| App | Local (development) | Production (deployed) |
|---|---|---|
| Backend | `npm run dev` loads `.env.development` | `npm start` (or anywhere `RENDER` is set) loads `.env.production`; on Render, set the values in the dashboard. See `.env.*.example`. |
| Web | `npm run dev` uses `.env.development` (Vite proxy to `DEV_API_TARGET`) | `npm run build` uses `.env.production` (same site as the page) |
| Reporter / Admin / Studio mobile | `npx expo start`: the API on the computer running Expo, port 4000, found automatically (Android emulator: `10.0.2.2`) | Release builds / APKs: `PROD_API` in `src/config.js` |

Variables already set in the shell (or on Render) win over the files. A mobile bundle built with `EXPO_PUBLIC_API_URL=...` uses that server instead, in any mode. Real `.env.development` / `.env.production` files hold secrets and are not committed.

Edit the code in each mobile app's own `src/` (for example `jaathiya-vaartalu-reporter-mobile/src`), not in `jv-mobile/`; run `./setup.sh` again to copy your changes in.

## GitHub workflows

Each project has its own workflow in `.github/workflows/`. It runs on a push to `main` or `feature/*` that changes that project (web builds also run on pull requests), or by hand from **Actions → Run workflow**.

| Workflow | Builds | Artifacts (main only; mobile builds are also released) |
|---|---|---|
| `jaathiya-vaartalu-reporter-mobile-android.yml` – Reporter mobile – Android | `jaathiya-vaartalu-reporter-mobile/` | `jv-reporter-apk` (app-release.apk) |
| `jaathiya-vaartalu-reporter-mobile-ios.yml` – Reporter mobile – iOS | `jaathiya-vaartalu-reporter-mobile/` | `jv-reporter-ios-simulator`; manual runs also `jv-reporter-ios-device` (.ipa) |
| `jaathiya-vaartalu-admin-mobile-android.yml` – Admin mobile – Android | `jaathiya-vaartalu-admin-mobile/` | `jv-admin-apk` (app-release.apk) |
| `jaathiya-vaartalu-admin-mobile-ios.yml` – Admin mobile – iOS | `jaathiya-vaartalu-admin-mobile/` | `jv-admin-ios-simulator`; manual runs also `jv-admin-ios-device` (.ipa) |
| `jaathiya-vaartalu-studio-mobile-android.yml` – Studio (E-paper) mobile – Android | `jaathiya-vaartalu-studio-mobile/` | `jv-studio-apk` (app-release.apk) |
| `jaathiya-vaartalu-studio-mobile-ios.yml` – Studio (E-paper) mobile – iOS | `jaathiya-vaartalu-studio-mobile/` | `jv-studio-ios-simulator`; manual runs also `jv-studio-ios-device` (.ipa) |
| `jaathiya-vaartalu-web.yml` – Web app – build | `jaathiya-vaartalu-web/` | `jv-web` (static site) |

**Releases (mobile apps, `main` only).** After a successful build on `main` with the production server, each mobile workflow publishes the file as a GitHub Release (`.github/scripts/release.sh`): `jv-<app>-android.apk`, `jv-<app>-ios-simulator.zip` and, from manual iPhone builds, `jv-<app>-ios.ipa`, tagged `<app>-<platform>-<YYYYMMDD>-<run>-<attempt>`. Anyone can download releases without a GitHub account; the newspaper website's **Downloads** page lists them by date. Builds of other branches, and manual runs pointed at another server, are not released. Artifacts are uploaded for `main` only, and `cleanup-branch-artifacts.yml` deletes other branches' artifacts every night (or by hand).

API URL: a manual run can take one as input. Otherwise the mobile builds use production (`https://jaathiya-vaartalu-studio-app.onrender.com`, `PROD_API` in `src/config.js`) and the web build uses the same site that hosts it.

iOS: the `-ios.yml` workflows build for the iOS Simulator on every push (no Apple account needed). A manual run can also build an installable iPhone `.ipa` on Expo's EAS servers (**iOS device build**: `preview` for registered iPhones, `testflight` for TestFlight). That needs an Apple Developer account, the repository secret `EXPO_TOKEN` and a one-time `npx eas-cli init` and `npx eas-cli credentials -p ios`; the steps are at the top of each `-ios.yml` file.

## Hosting the web app

**Easiest: on the API server.** Build it once on the server (`cd jaathiya-vaartalu-backend && npm run build:web`), or add it to the Render build command: `npm install && npm run build:web`. The API then serves it at `https://<your-api>/app/`. Same site, so no CORS setup, and the **Open layout studio** link opens the studio already signed in.

**Elsewhere** (Netlify, Cloudflare Pages, GitHub Pages, …): build with `VITE_API_BASE=https://<your-api> npm run build` (or run the web workflow by hand with that API URL and download its artifact), upload `dist/`, and add the site's address to `CORS_ORIGINS` in the server's `.env`, e.g. `CORS_ORIGINS=https://news.example.com`. The studio will ask editors to sign in once more, since it is on another site.

## Getting APKs for testing

**Fastest:** run `./publish-to-github.sh` (optionally with your API URL). It commits everything to `feature/news-desk-epaper`, pushes, waits for the three free Android builds and saves the APKs to `apk/reporter/`, `apk/desk/` and `apk/studio/` (`app-release.apk` in each).

Or pick one of these. All three are free. Examples use `jaathiya-vaartalu-reporter-mobile`; swap in `jaathiya-vaartalu-admin-mobile` for the Admin app or `jaathiya-vaartalu-studio-mobile` for the Studio app.

**A. GitHub Actions (no tools on your PC).** Push this folder to a GitHub repo. Open **Actions → Reporter mobile – Android** (or **Admin mobile – Android**, **Studio (E-paper) mobile – Android**) **→ Run workflow**, enter your API URL, and wait about 15–25 minutes. Builds of `main` appear under **Releases** (and on the newspaper website's Downloads page): download `jv-<app>-android.apk` and install it on the phone (allow "Install unknown apps"). Public repos build free; private repos use the free monthly minutes.

**B. Expo EAS cloud build.** Needs a free Expo account.
```bash
cd jaathiya-vaartalu-reporter-mobile && ./setup.sh && cd jv-mobile
npm install -g eas-cli && eas login
eas build -p android --profile preview      # prints a download link / QR for the APK
```

**C. Build on your own PC.** Needs Android Studio (SDK) and JDK 17.
```bash
cd jaathiya-vaartalu-reporter-mobile && ./setup.sh && cd jv-mobile
npx expo prebuild --platform android
cd android && ./gradlew assembleRelease
# APK: android/app/build/outputs/apk/release/app-release.apk
```

The test APK is signed with the debug key: fine for sharing with your team, not for the Play Store. For a local server, use your PC's Wi-Fi IP (e.g. `http://192.168.1.10:4000`) as the API URL; plain `http` is allowed for this reason. The phone and PC must be on the same Wi-Fi.

## Free build, deployment and hosting

Free tiers change often, so confirm the current limits on each provider's pricing page before you commit.

| Need | Free option | Notes |
|---|---|---|
| Database | **MongoDB Atlas M0** | 512 MB shared cluster; plenty for text. Keep photos out of the DB. |
| Photos | **Cloudinary free plan** | Auto-resizes and compresses; the API already uploads there when `CLOUDINARY_URL` is set. Alternatives: Supabase Storage, Cloudflare R2 free tier. |
| API + studio + reader + web apps | **Render free web service** | Deploy from GitHub, root dir `jaathiya-vaartalu-backend`, build `npm install && npm run build:web`, start `npm start`. Sleeps after ~15 min idle; first request then takes ~30–60 s. Alternatives: Google Cloud Run free tier (no sleep cost issues, needs billing card), Fly.io/Railway (paid now). |
| Android build | **Expo EAS Build free tier** | `npx eas build -p android --profile preview` (in each app's `jv-mobile/`) gives an APK you can share directly. Free builds are queued and limited per month; or build locally with `npx expo run:android`. |
| Distribution | APK link / WhatsApp | Free. Google Play needs a one-time US$25 developer fee; Apple App Store needs US$99/year. |
| Public e-paper site | Served by the API at `/epaper/<link>` | Optional: put a custom domain in front with Cloudflare (free). |
| Code & CI | GitHub (free) | Render auto-deploys on each push. |
| Push notifications (later) | Expo Push | Free. |

Tips for the free tier: set up a free uptime ping (e.g. cron-job.org every 10 min during working hours) so the API is awake when the desk starts, and keep phone photos at quality 0.6 (already set) to save storage.

## Next steps worth adding

Server-side PDF of each edition (Puppeteer) for WhatsApp sharing, an ads slot type, page-level comments between editors, and push notifications to reporters when news is sent back.
