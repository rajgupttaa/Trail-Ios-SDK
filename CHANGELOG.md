# Changelog

## 0.2.1

Corrects the documented API host to `https://wakeline.io`.

0.2.0 documented `https://app.usewakeline.io`, which does not resolve —
`usewakeline.io` was never a registered domain. Anyone who copied the README
would have pointed the SDK at nothing. No code behaviour changed; `host:` has
always been whatever you pass to `start`.

```diff
-Wakeline.shared.start(apiKey: "trl_pub_…", host: "https://app.usewakeline.io")
+Wakeline.shared.start(apiKey: "trl_pub_…", host: "https://wakeline.io")
```

## 0.2.0

Renamed from Trail to Wakeline. **Source-breaking** — the product ships as
Wakeline, and a module name is effectively permanent once anyone imports it, so
this is deliberately done before the SDK has users rather than after.

To upgrade, rename the import and the facade:

```diff
-import TrailSDK
-Trail.shared.start(apiKey: "trl_pub_…", host: "https://app.usetrail.io")
+import WakelineSDK
+Wakeline.shared.start(apiKey: "trl_pub_…", host: "https://app.usewakeline.io")
```

- Module/product/target `TrailSDK` → `WakelineSDK`.
- `Trail` → `Wakeline`, `TrailAPI` → `WakelineAPI`, `TrailEventType` →
  `WakelineEventType`, `TrailTheme` → `WakelineTheme`.
- `UserDefaults` keys `trail.*` → `wakeline.*`. This resets the anonymous id and
  frequency state on upgrade, so a guide capped at "show once" may show again.
- Documented host corrected to `https://app.usewakeline.io`; `app.usetrail.io`
  never resolved. (Both were wrong — see 0.2.1.)
- Publishable key prefix is unchanged (`trl_pub_…`) — that is what the server
  issues.
- Added CI: every push now builds and tests against a real iOS SDK on a macOS
  runner, which is what gates this tag.

## 0.1.0

Initial release — native iOS SDK (v0 vertical slice).

- `Trail.shared` API: `start`, `identify`, `track`, `screen`, `show`, `reset`, `flush`.
- Fetches published flows + project theme from `/api/sdk/flows`; batched analytics
  to `/api/ingest`; cross-device frequency state via `/api/sdk/state`.
- Targeting engine (audience + AND/OR trait rules + URL glob) ported from the web
  SDK, with unit tests.
- Frequency caps: `ONCE` / `EVERY_VISIT` / `UNTIL_DONE` + don't-show-again.
- Native SwiftUI renderers for **Modal** and **Banner** (themed, multi-step).

### Not yet (planned)
- Tooltip / hotspot / survey / checklist renderers.
- Session replay capture.
