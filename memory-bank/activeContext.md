# Active Context — SweetHome

## Current Focus
Core Docker stack (`mosquitto`, `frigate`, `homeassistant`) is deployed and verified on the **Mac Mini M2 (`192.168.1.249`)** via SSH (`ssh macmini`). The **Frigate** container is currently **temporarily stopped** per user request (`docker compose stop frigate` on 2026-12-23 10:25 +07:00), while `homeassistant` and `mosquitto` remain running.

## Recent Changes & Commits (`main`)
- `b1ebb04` — Offset `test_send_last_clip_telegram` window to `NOW-45` → `NOW-30` so Frigate segments are flushed to disk before fetching.
- `a337e6b` — Lowered Frigate retention for Mac Mini disk headroom (`motion: 1d`, `detections: 3d`, `alerts: 5d`, `snapshots: 7d`), added `review.alerts.labels` (`person`, `crying`, `sobbing`, `scream`), added `homeassistant/packages/baby_clips.yaml` + `homeassistant/scripts/fetch_frigate_clip.sh`, and added HA-configurable Telegram clip tier toggles (`Alerts`, `Detections`, `Motion`, `Snapshots`, max length, cooldown) on the `"Em bé"` dashboard.
- `9137a13` — Switched `"Em bé"` dashboard to `custom:advanced-camera-card` (`v8.3.0`, installed via HA `Marketplace`) preferring `MSE` over `WebRTC` for native AAC audio; set `record.alerts/detections.retain.mode: all` and default `live.streams` to `imou_crib_sub` (`H.264 + AAC`).
- `bf9c63a` — Removed redundant `ffmpeg:...#audio=aac` transcode in `go2rtc` after `ffprobe` proved IMOU outputs native `AAC` on both streams.
- `10ca79f` — Replaced removed `target:` key with `chat_id:` in `telegram_bot.send_photo` / `send_message` for HA 2026.
- `7cb1c4f` — Corrected `detect.height` from `360` → `480` to match actual IMOU sub-stream (`640×480`), and mounted persistent `./frigate/data:/config` volume.
- `6dc4e8d` — Updated Frigate `record:` to 0.17/0.18 schema (`continuous`/`motion`), removed deprecated `lovelace.mode` in HA 2026, added `availability:` guards on numeric template sensors.
- `62926ea` — Remapped Frigate host port to `5001:5000` to avoid macOS AirPlay Receiver (`ControlCenter`) conflict.
- `fbf0d76` — Initial project scaffold (Docker, Mosquitto, Frigate, ESPHome, HA packages, Zalo script, docs, `.gitattributes`).

## Active Considerations & Open Items
- **Frigate stopped:** `camera.nursery_cam` shows `Unavailable` in HA until `docker compose start frigate` is run.
- **Telegram `chat_id` verification:** Earlier error showed the bot's own numeric ID (`8217186277`) was entered instead of the user's personal `chat_id`. User should verify both HA **Telegram Bot** `Allowed chat IDs` and `~/sweethome/homeassistant/secrets.yaml` contain their real personal (or group) `chat_id`, then test `Gửi thử Ảnh` and `Gửi thử Clip 15s`.
- **Telegram bot token hygiene:** Recommend rotating the bot token via `@BotFather` (`/revoke`) if desired, since raw `.storage/core.config_entries` output was briefly displayed during an earlier diagnostic grep.
- **Zalo Bot credentials:** `zalo_bot_token` and `zalo_chat_id` in `~/sweethome/homeassistant/secrets.yaml` still had `YOUR_` placeholders when last checked.
- **Frigate `zone: crib` coordinates:** Still using default placeholder polygon (`0.2,0.2,0.8,0.2,0.8,0.9,0.2,0.9`); needs manual dragging over the actual crib mattress in Frigate UI once Frigate is started back up.
- **ESP32 hardware:** User owns ESP32 DevKit (Wi-Fi + Bluetooth) but has not yet purchased the temperature/humidity sensor (`SHT41`/`SHT31`/`BME280`).
- **Disk headroom on Mac Mini:** ~`17 GB` free (`92%` used) as of 2026-12-23 09:57; monitor `~/sweethome/docker/frigate/storage/` periodically.
- **Optional DHCP Reservation:** Recommend reserving `192.168.1.249` (Mac Mini) and `192.168.1.194` (IMOU camera) on the router.

## Next Steps
1. When user requests, restart Frigate (`docker compose start frigate`).
2. Confirm personal Telegram `chat_id` works with `Gửi thử Ảnh` and `Gửi thử Clip 15s`.
3. Fill `zalo_bot_token` and `zalo_chat_id` on Mac Mini and test `send_zalo.sh`.
4. Fine-tune `zone: crib`, `motion` masks, and `audio` thresholds (`crying` / `min_volume`) in Frigate UI after real-world nursery observation.
5. Purchase `SHT41` (or `SHT31`/`BME280`), wire to ESP32 DevKit (`GPIO21`/`GPIO22`, `3V3`, `GND`), flash `esphome/crib-sensor.yaml`, and confirm HA entity IDs in `baby_environment.yaml`.

## Important Learnings & Insights
- **Home Assistant `2026.12.3`:** HACS is retired/merged into core as **Settings → Marketplace**; HA automatically removes `custom_components/hacs` on startup.
- **HA 2026 `telegram_bot`:** Uses `chat_id:` (not `target:`) inside `data:`; `configuration.yaml` removed `lovelace.mode`.
- **Frigate `0.18.4`:** Removed `record.retain`; uses `record.continuous` / `record.motion` + `alerts.retain` / `detections.retain`.
- **IMOU Ranger 2 3MP (`192.168.1.194`):** Main stream is `HEVC 2304×1296 + AAC`; sub-stream is `H.264 640×480 + AAC`. Can occasionally hang its RTSP daemon (`TCP 554` accepts, sends 0 bytes → `i/o timeout`) — resolved by toggling off Privacy Mode or rebooting the camera.
- **Live audio in browsers:** Prefer `MSE` over `WebRTC` for `H.264 + AAC` so audio plays natively without transcoding.
- **PowerShell → SSH quoting:** Passing double quotes inside single quotes from Windows PowerShell to `ssh macmini` strips inner quotes and breaks remote `zsh` parsing; avoid nested double quotes or pass simple commands / stdin.
