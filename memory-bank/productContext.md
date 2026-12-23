# Product Context — SweetHome Baby Monitor

## Why This Project Exists
Commercial baby monitors often lock users into cloud subscriptions, expose indoor video to third-party servers, lack reliable integration with household notifications (Zalo/Telegram), and do not combine crib environmental telemetry with audio/video events.

SweetHome provides a private, low-cost, customizable baby monitor using hardware the user already owns (Mac Mini M2, IMOU Ranger 2 3MP, ESP32 DevKit) plus an inexpensive I2C temperature/humidity sensor.

## Problems Solved
- **Blind spots in nursery climate:** Tracks temperature, humidity, and dew point near the crib and alerts with cooldown before conditions become uncomfortable.
- **Missed crying or movement events:** Local audio AI (YAMNet via Frigate) catches crying/sobbing/screaming even in a dark room when visual motion is low.
- **Alert fatigue & manual pauses:** Uses a debounced state machine (`ngủ` → `cựa_quậy` silently, `thức` / `khóc` alert) plus `tạm_tắt` (manual mute, 15-minute Telegram snooze, or optional IMOU Privacy Mode).
- **Convenient live viewing & playback:** Browser-friendly live video **with native AAC audio** via Advanced Camera Card (`MSE` mode), plus clip retention on Mac Mini and optional MP4 forwarding to Telegram.
- **Disk safety on Mac Mini:** Tight retention windows keep storage bounded while Telegram stores important clips off-device for free.

## User Experience Goals
- **One dashboard ("Em bé")** in Home Assistant sidebar: live view with audio toggle & clip browser, baby state & mute controls, Telegram clip tier switches, test buttons (`Gửi thử Ảnh`, `Gửi thử Clip 15s`), temperature/humidity gauges, and 24h history graphs.
- **Actionable Telegram alerts:** Inline buttons to acknowledge, snooze 15 minutes, or grab a fresh snapshot directly from chat.
- **Family-friendly Zalo alerts:** Simple image + Vietnamese caption notifications for relatives without requiring Home Assistant access or public port forwarding.
