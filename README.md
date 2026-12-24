# RailFast BD

Flutter Android starter application for preparing Bangladesh Railway journeys and continuing on the official e-ticket website.

## Current included features
- Journey form: origin, destination, date, train preference, class, passenger count (1-4), seat preference, and alternate-bogie preference.
- Local saved journey history using SharedPreferences.
- Official Bangladesh Railway login page inside an Android WebView.
- Telegram test notification settings stored using Android secure storage.
- GitHub Actions workflow to build a release APK.

## Important integration boundary
This version does **not** yet automate live availability checks, seat selection, passenger submission, or booking creation. The public login page only exposes a JavaScript-required application shell to unauthenticated inspection. A real site-specific automation adapter requires inspection of the authenticated booking screens and confirmation of the exact permitted actions. It must not bypass CAPTCHA, OTP, queues, rate limits, access controls, or other security checks. Login, verification, and payment remain user-controlled.

Do not commit Railway credentials, OTPs, NID details, Telegram bot tokens, or chat IDs to GitHub. Do not share them in chat.

## Build from Android using GitHub Actions
1. Create a GitHub repository named `railfast-bd` (or use your preferred name).
2. Upload the contents of this ZIP to the repository root.
3. Open the repository's **Actions** tab.
4. Select **RailFast BD Android Build** and tap **Run workflow**, or push a commit to `main`.
5. When the run completes, open its **Artifacts** section and download `RailFast-BD-APK`.

The workflow uses Flutter 3.29.3 and Java 17. It runs `flutter analyze` before building.


## Sanitized page inspection (diagnostic build)

Open **Open official booking**, sign in yourself if needed, and navigate to a Railway page.
Tap the magnifying-glass icon or **INSPECT** at the bottom. The app lists visible control
metadata (tag, type, ID, name, role, label, class, safe link path and screen bounds) and
shares a JSON report after you review it.

The inspector intentionally does not read input values, password fields, OTP values,
cookies, local storage, session tokens or browser authentication data. It also redacts
common email and Bangladesh phone-number patterns from visible text. Review the report
before sharing it. This is a diagnostic tool, not seat-selection automation.
