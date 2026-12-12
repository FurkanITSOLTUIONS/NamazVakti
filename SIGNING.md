# iOS signing & installing (temporary / permanent)

The IPA on the release page is **unsigned**. iOS will only run it after it is
signed (or installed through TrollStore). This guide lists the working routes,
from most permanent to most temporary.

| Device / iOS | Best route | Cost | Expiry |
| --- | --- | --- | --- |
| iPhone 12, iOS 16.0–16.6.1 (or 17.0) | **TrollStore** | free | never |
| Any iOS, no Mac | **SideStore / Sideloadly** + free Apple ID | free | 7 days |
| Any iOS with a Mac | **Xcode** + free Apple ID | free | 7 days |
| Any iOS | **Xcode** + paid Apple Developer | $99/yr | 1 year |

> The home-screen widget needs the **App Groups** capability. That works with
> TrollStore, a paid account, or Xcode with a paid team. On a free Apple ID the
> app still installs; the widget may only show its placeholder.

## 1. TrollStore (permanent, recommended for iOS 16)

No signing, no 7-day expiry, no 3-app limit. Keeps the app entitlements, so the
widget works.

1. Install TrollStore with **TrollInstallerX**:
   https://github.com/alfiecg24/TrollInstallerX/releases
2. Open TrollStore: https://github.com/opa334/TrollStore/releases
3. Download `NamazVakti.ipa` from the [latest release](../releases/latest).
4. In TrollStore tap **+** → pick the IPA → **Install**.

Requires the iOS version/device to be supported by TrollStore. Check the
TrollStore README before starting.

## 2. SideStore (free Apple ID, 7-day refresh)

https://sidestore.io · https://github.com/SideStore/SideStore/releases

1. Install SideStore using the official guide for your OS (Windows/macOS/Linux).
2. Pair your device, install the SideStore app with your free Apple ID.
3. In SideStore → **My Apps** → **+** → select `NamazVakti.ipa`.
4. To refresh before the 7-day expiry, open SideStore and tap **Refresh All**
   (LocalDevVPN / WireGuard must be connected).

Free Apple ID limit: **3 sideloaded apps**, each expires after **7 days**. A
second free Apple ID frees one slot. SideStore's Anisette hint from the release
notes: server `SideStore (New)` → `https://new.ani.sidestore.io`.

## 3. AltStore (free Apple ID, 7-day refresh)

https://altstore.io — same idea as SideStore. Install AltServer on a computer,
use it to install AltStore on the phone, then open the IPA from AltStore →
**My Apps** → **+**.

## 4. Sideloadly (free Apple ID, 7-day refresh)

https://sideloadly.io (Windows + macOS)

1. Connect the iPhone to the computer and trust it.
2. Open Sideloadly, drag `NamazVakti.ipa` in, enter your Apple ID.
3. Enter the Apple ID password / app-specific password and the 2FA code.
4. Start; then trust the developer in **Settings → General → VPN & Device
   Management**.

## 5. Xcode (Mac)

```bash
cd flutterapp
open ios/Runner.xcworkspace
```

Select the **Runner** target → **Signing & Capabilities**:

1. Tick **Automatically manage signing**, pick your Team (a free Apple ID works).
2. If your team has no App Groups, delete the **App Groups** capability from
   Runner and from the `NamazVaktiWidget` target (widget will be a placeholder).
3. Plug in the iPhone, select it as the run destination, press **Run**.

For a permanent install use a paid Apple Developer account
(https://developer.apple.com/programs/) so the signature lasts a year and App
Groups / the widget work.

## 6. Automated signing in GitHub Actions (paid account)

`sign-ios.yml` can produce a signed IPA in CI. It needs these repository secrets
(Settings → Secrets and variables → Actions):

| Secret | Meaning |
| --- | --- |
| `APPLE_TEAM_ID` | 10-character Team ID |
| `APPSTORE_API_KEY_ID` | App Store Connect API key ID |
| `APPSTORE_API_ISSUER_ID` | App Store Connect API issuer ID |
| `APPSTORE_API_PRIVATE_KEY` | contents of the `AuthKey_XXXX.p8` file |

Create the key at https://appstoreconnect.apple.com → Users and Access →
Integrations → App Store Connect API (role **App Manager**). Then run the
**Sign iOS IPA** workflow from the Actions tab and download the artifact.

## Troubleshooting

- **"Unable to install / integrity could not be verified"** — the certificate was
  revoked or expired. Re-sign with SideStore/Sideloadly or use TrollStore.
- **App Groups / widget empty on free signing** — expected; free teams cannot use
  App Groups. TrollStore or a paid team fixes it.
- **"Maximum number of apps"** — free Apple ID limit (3). Remove an app or use a
  second Apple ID.
- **7-day expiry** — refresh with SideStore/AltStore, or move to a paid account.
- Avoid random "enterprise certificate" download sites: the certificate is shared
  with strangers, can be revoked at any time, and you are trusting unknown code.
