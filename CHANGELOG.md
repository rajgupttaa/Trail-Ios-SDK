# Changelog

## 0.1.0

Initial release — native iOS SDK (v0 vertical slice).

- `Wakeline.shared` API: `start`, `identify`, `track`, `screen`, `show`, `reset`, `flush`.
- Fetches published flows + project theme from `/api/sdk/flows`; batched analytics
  to `/api/ingest`; cross-device frequency state via `/api/sdk/state`.
- Targeting engine (audience + AND/OR trait rules + URL glob) ported from the web
  SDK, with unit tests.
- Frequency caps: `ONCE` / `EVERY_VISIT` / `UNTIL_DONE` + don't-show-again.
- Native SwiftUI renderers for **Modal** and **Banner** (themed, multi-step).

### Not yet (planned)
- Tooltip / hotspot / survey / checklist renderers.
- Session replay capture.
