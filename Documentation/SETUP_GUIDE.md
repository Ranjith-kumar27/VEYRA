# VEYRA — Setup, Build & TestFlight Deployment Guide

**Owner:** Ranjithkumar  
**Minimum Xcode:** Xcode 16+ (Swift 5.10 / Swift 6 toolchain, iOS 17.0+ SDK)

---

## 1. Opening & Configuring the Project

1. Open `VEYRA.xcodeproj` in Xcode on macOS.
2. Select the `VEYRA` project in the Navigator and configure **Signing & Capabilities** for both targets (`VEYRA` and `VEYRAWidgets`):
   - Select your Apple Developer Team.
   - Verify App Group `group.com.ranjithkumar.veyra.shared` is enabled for both `VEYRA` and `VEYRAWidgets`.
3. Configure environment endpoints in `Configs/Development.xcconfig` and `Configs/Production.xcconfig`:
   - `VEYRA_API_BASE_URL` — Your HTTPS Supabase / API gateway URL.
   - `VEYRA_PUBLIC_ANON_KEY` — Public client key (never place private service-role or LLM API keys in `.xcconfig`).
   - Note: Without remote configuration, VEYRA runs cleanly in **offline-first local mode**.

---

## 2. Building and Running Tests

Run from Xcode (`⌘U`) or terminal on macOS:

```bash
xcodebuild test \
  -project VEYRA.xcodeproj \
  -scheme VEYRA \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=latest'
```

---

## 3. Release & TestFlight Checklist

1. **Versioning Strategy:** Semantic versioning (`MARKETING_VERSION = 1.0.0`, incrementing `CURRENT_PROJECT_VERSION` per TestFlight upload).
2. **Release Configuration:** Switch Scheme Run/Archive build configuration to `Release` (`Configs/Production.xcconfig`).
3. **Archive:** `Product → Archive` in Xcode (`Any iOS Device (arm64)`).
4. **Distribute:** Upload to **App Store Connect → TestFlight**, assign internal/external testers, and verify Privacy Manifest (`PrivacyInfo.xcprivacy`) compliance.
