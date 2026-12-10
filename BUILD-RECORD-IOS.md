# cardonce-ios — iOS Build Record

Stage: BUILDING (advanced from NOT STARTED on 2026-12-09, ios-port-push-daily).

## 2026-12-09
- Capacitor 7 + SPM project scaffolded — www/ = the shipped Android v1.1.0 (vc2) core (`~/workspace/google-play-apps/disc-golf/app-src-v11/assets/index.html`, 142,584 B, SHA-256 56be31b7… == the BUILD-RECORD shipped-asset hash). Version 1.1 (2) (Android versionName 1.1 / versionCode 2), deployment target iOS 15.0, iPhone.
- Pricing evidence: FREE + $0.99 `pro_unlock` IAP — BUILD-RECORD.md tier map ("PRO (`pro_unlock`, $0.99 one-time)") + Play listing-text.md + the shipped core's own billing calls (BillingBridge against product `pro_unlock`, "$0.99" the only price string in the asset). Play filing 2026-11-18: pro_unlock ("CardOnce Pro") created + ACTIVATED at $0.99 before the production release.
- iOS cuts (iOS copy ONLY): promo-code entry fully REMOVED (Pro-sheet HTML block, More Pro-card promo branch + entry, PROMO_SALT/HASHES, sha256hex, applyPromo + try-state/throttle, promo entitlement in backup payload + restore re-grant span, erase-all promo refs; `isPro()` is purchase-only on iOS) — verified 0 remaining "promo" hits in www/index.html. Store wording: "Play billing" → "App Store billing" (4 occurrences, 0 remain; no "Google Play" strings exist in this core). Both inline JS blocks pass `node --check`.
- Native bridge: CardOnceBridgePlugin.swift + StoreKitManager.swift — fleet contract modeled on Medic/Blackout: BillingBridge {getState, refresh, buy, restore} via StoreKit 2 `pro_unlock`, state pushed through `window.__onBilling` in the Android JSON shape; AndroidBridge {saveTextFile, saveBlob, setBackDepth} → share sheet. The plugin's document-start shim also mirrors the Android shell's BLOB_SHIM (the core's CSV/backup downloads are blob anchors — clicks are intercepted, the blob is converted and routed to saveBlob) and its inset transport (real safe-area insets pushed via `window.__setInsets` into the --sat/--sab CSS vars). ViewController registers the plugin; Main.storyboard class set accordingly; alternate icons declared in Info.plist.
- Icons: real 1024 icon rendered from the Play icon-512 (`release/listing/icon-512.png`) + 2 hue-variant alternates (AppIconAlt1 +50°, AppIconAlt2 +110°) baked into the binary + branded splash (dark green #0C120C + centered icon, 2732×2732).
- Bundle ID registered via ASC API: com.mergifystudios.cardonce (internal ID A8W263K75B). Profile "CardOnce App Store" 71bea4b3-9890-42b9-8e44-383148506047 (ACTIVE), saved 0600 in the apple goal hidden_files. Fleet Apple Distribution cert H6W82FWTPQ.
- GitHub repo merg357/cardonce-ios created (private) via the GitHub API and main pushed (initial commit da0fbb0, 37 files, node_modules excluded). 7 CI secrets set (same set as the sibling port repos). Compile-proof CI SUCCESS — run 48313505110.
- Listing pack prepared from the on-disk Play listing record: appstore/listing.md (name "CardOnce: Disc Golf Scorecard", subtitle, full description, keywords, Data Not Collected; privacy URL https://mergifystudios.com/cardonce/privacy.html, live per the Android record).

## Open items (next step)
1. ASC app record (web UI only) → pro_unlock product → signed build → TestFlight → screenshots/metadata → submit.

- ASC app record CREATED 2026-12-09: **6845272559** (CardOnce: Disc Golf Scorecard, bundle com.mergifystudios.cardonce) — via scripted ASC web session (tunnel route, asc_create_app_tun2.py); verified by ASC API GET /v1/apps.
