# Release guide: from Windows to TestFlight and the App Store

You never need a Mac. GitHub builds the iPhone app on its own Mac computers
(free for public repositories) and uploads it to App Store Connect.

App ID used everywhere: **`com.appsbysheks.fukdo`**

---

## Part A — one-time setup (about 30 minutes)

### 0. Turn on the GitHub Actions workflows
They are in `ci/workflows/` (GitHub needs an extra permission to add workflow files). In the project folder:
```powershell
gh auth refresh -h github.com -s workflow     # approve in the browser
git mv ci/workflows .github/workflows
git commit -m "Turn on GitHub Actions"
git push
```

### 1. Apple Developer Program
You need a paid membership ($99 / year): <https://developer.apple.com/programs/enroll/>.
Wait until Apple confirms it (can take 1–2 days).

### 2. Register the Bundle ID
1. Open <https://developer.apple.com/account/resources/identifiers/list>
2. Click **+** → **App IDs** → **App** → Continue.
3. Description: anything (e.g. `Todo app`). Bundle ID: **Explicit** → `com.appsbysheks.fukdo`
4. Capabilities: leave everything off (the app needs none). Click **Continue** → **Register**.

### 3. Create the app in App Store Connect
1. Open <https://appstoreconnect.apple.com/apps> → **+** → **New App**.
2. Platform **iOS**, Name = your final app name (must be unique on the App Store, max 30 characters),
   Primary language English, Bundle ID `com.appsbysheks.fukdo`, SKU e.g. `todo-001`, Full Access.

### 4. Create an App Store Connect API key
1. Open <https://appstoreconnect.apple.com/access/integrations/api> (Users and Access → Integrations).
2. If asked, click **Request Access** first. Then **Team Keys** → **+**.
3. Name `GitHub Actions`, Access **App Manager** → Generate.
4. Write down the **Issuer ID** (top of the page) and the **Key ID**.
5. Click **Download** — you can only download the `.p8` file once. Keep it safe, never commit it.

### 5. Put the secrets into GitHub
In the project folder on your laptop:

```powershell
powershell -ExecutionPolicy Bypass -File tool\set_ios_secrets.ps1
```

It asks for the Issuer ID, the Key ID and the `.p8` path, and stores four repository secrets:
`APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_IDENTIFIER`, `APP_STORE_CONNECT_PRIVATE_KEY`,
`CERTIFICATE_PRIVATE_KEY`. (You can also add them by hand: repo → Settings → Secrets and variables → Actions.)

### 6. Set the app name and icon
```powershell
dart run tool/set_app_name.dart "Your App Name"
```
Replace `assets/icon/app_icon.png` with your 1024 × 1024 PNG (**no transparency, no rounded corners**), then:
```powershell
dart run flutter_launcher_icons
git add -A; git commit -m "App name and icon"; git push
```

---

## Part B — every new TestFlight build

1. GitHub → **Actions** → **iOS → TestFlight** → **Run workflow** (branch `main`).
2. Wait ~20–30 minutes until it turns green.
3. App Store Connect → your app → **TestFlight**. The build shows "Processing" for 5–15 minutes.
4. First time only: **Internal Testing** → **+** → create a group → add yourself as tester.
5. On your iPhone, install **TestFlight** from the App Store and accept the invite.

Each run uses a new build number automatically, so you can run it as often as you like.
To change the version shown in the store (1.0.0), edit `version:` in `pubspec.yaml`.

If the run fails, open the red step to read the error. Common ones:
- *Missing repository secret* → repeat step 5.
- *No app with bundle id* → finish steps 2 and 3.
- *Maximum number of certificates* → developer.apple.com → Certificates → revoke an old "Apple Distribution" certificate you no longer use.

---

## Part C — submit to the App Store

In App Store Connect → your app → the version page (1.0 Prepare for Submission):

| Field | What to enter |
|---|---|
| Screenshots | iPhone 6.9" (1320 × 2868 or 1290 × 2796). Take 3–6 on an iPhone 15/16 Pro Max with the TestFlight build. |
| Promotional text / Description | Your own words. Do not mention other apps or "Android". |
| Keywords | e.g. `todo,to-do,tasks,voice,checklist,planner,reminders` |
| Support URL | `https://abhi153628.github.io/goofu-app/support.html` |
| Marketing URL | optional |
| Version / Copyright | `1.0` / `2026 Your Name` |
| Build | pick the TestFlight build |
| Sign-In required | **No** |
| Review notes | "No account needed. No sign-in. First screen: tap Get Started. Tap + to add a to-do, the round button under it to add one by voice. Settings is the round button top right." |

**App Information:** Category **Productivity**. Privacy Policy URL: `https://abhi153628.github.io/goofu-app/privacy.html`.
**App Privacy:** answer **"No, we do not collect data from this app."**
**Age Rating:** answer *None* / *No* to everything → 4+.
**Pricing:** Free. Then **Add for Review** → **Submit**.

See `docs/APP_STORE_CHECKLIST.md` for why each item matters.
