# Wakeline iOS SDK

Native, no-code in-app onboarding for iOS — tooltips, modals, banners, surveys,
and checklists driven from the Wakeline dashboard. The SDK talks to the same public
API as the web SDK (`/api/sdk/flows`, `/api/sdk/state`, `/api/ingest`) and
renders guides as **native SwiftUI** (no WebView).

> Status: **v0 vertical slice.** Core (config, identify, events, targeting,
> frequency, cross-device state) + native **Modal** and **Banner** renderers are
> implemented end-to-end. Tooltip/hotspot/survey/checklist renderers are next
> (they reuse the same engine + presenter) — see [Roadmap](#roadmap).

## Install

Swift Package Manager. In Xcode: **File → Add Packages…** and paste the repo URL:

```
https://github.com/rajgupttaa/wakeline-ios.git
```

…or add it to your `Package.swift`:

```swift
.package(url: "https://github.com/rajgupttaa/wakeline-ios.git", from: "0.1.0")
```

Then `import WakelineSDK`.

## Quick start

```swift
import WakelineSDK

// App launch (e.g. in your App init or AppDelegate):
Wakeline.shared.start(
    apiKey: "trl_pub_…",                 // your publishable key
    host: "https://app.usewakeline.io"      // your Wakeline API host
)

// After login — identify the user (+ traits to target & label them):
Wakeline.shared.identify("user_42", traits: [
    "name": "Ellen Ripley",
    "email": "ellen@acme.test",
    "plan": "pro",
])

// Tell Wakeline which screen the user is on (fires url_match guides):
Wakeline.shared.screen("home")

// Track a custom event (fires event-triggered guides + analytics):
Wakeline.shared.track("clicked_upgrade", properties: ["from": "navbar"])

// Present a specific guide on demand:
Wakeline.shared.show("flow_id")

// On logout:
Wakeline.shared.reset()
```

Every call is safe to make before `start()` finishes and **never throws** — Wakeline
fails silently so it can never break your app.

## How triggers map to native

| Web trigger      | Native equivalent                                             |
|------------------|---------------------------------------------------------------|
| `page_load`      | Fires after `start()` (and after `identify`) for the session  |
| `url_match`      | Matched against the name you pass to `Wakeline.shared.screen(_:)` |
| `event`          | Fired by `Wakeline.shared.track(_:)` when the names match         |
| `manual`         | `Wakeline.shared.show(_:)`                                        |
| `element_click`  | Treated as manual (no DOM on native)                          |

Targeting (audience + AND/OR trait rules) and frequency caps
(`ONCE` / `EVERY_VISIT` / `UNTIL_DONE`, plus "don't show again") behave exactly
like the web SDK — the rule engine is a direct port, covered by unit tests.

## Privacy

- Only a publishable key is embedded (read-only for published flows + event
  writes), the same trust model as the web snippet.
- Identity/traits are sent only when you call `identify`. Without it, users stay
  anonymous (events keyed by a locally-generated anonymous id).

## Architecture

```
Wakeline (public facade)
 ├─ WakelineAPI         networking → /api/sdk/flows, /api/sdk/state, /api/ingest
 ├─ UserStore        identity + traits (thread-safe, persisted)
 ├─ EventQueue       batched analytics (size/timer/background flush)
 ├─ FrequencyStore   ONCE / EVERY_VISIT / UNTIL_DONE + don't-show-again
 ├─ Targeting2       audience + AND/OR trait rules + url glob (ported from web)
 └─ FlowEngine       trigger → eligibility → present; emits events + state
      └─ Presenter (ObservableObject)
           └─ OverlayWindow (UIWindow above the app)
                └─ OverlayRoot → ModalView | BannerView   (SwiftUI, themed)
```

## Roadmap

- Tooltip / hotspot renderers (anchor to a native view via a `Wakeline.anchor(_:id:)`
  registry, since there's no DOM selector on native).
- Survey (NPS / rating / choice / text) and Checklist renderers.
- Session replay capture (native view-hierarchy snapshots).
- Android parity (Kotlin) — the core layer (models, networking, targeting,
  frequency) maps 1:1.

## Tests

```bash
cd sdk-ios && swift test
```

Covers the targeting operators, audience/match logic, URL globbing, frequency
caps, and JSON bridging.
