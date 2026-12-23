# Progress — SweetHome

## What Works (Verified Live)
- [x] Full repo scaffolded, version-controlled on GitHub (`losblancos113/sweethome`, `main`), and cloned to `~/sweethome` on Mac Mini M2.
- [x] Docker Compose stack runs cleanly on ARM64 (`mosquitto 2.1.4`, `frigate 0.18.4`, `homeassistant 2026.12.3`).
- [x] Mac Mini IP `192.168.1.249` verified serving HA (`:8123` HTTP 200) and MQTT (`:1883`).
- [x] IMOU Ranger 2 3MP (`192.168.1.194`) stream verified via `ffprobe`: native `AAC` on both `subtype=0` (`HEVC 2304×1296`) and `subtype=1` (`H.264 640×480`).
- [x] Frigate CPU AI (~`15–22 ms`), motion tracking, YAMNet audio RMS/dBFS, and live snapshots (~`41–53 KB` JPEG) verified.
- [x] Frigate `0.18.4` schema & persistent `/config` volume (`./frigate/data`) verified clean.
- [x] Frigate MP4 clip export (`/api/nursery_cam/start/<S>/end/<E>/clip.mp4`) smoke-tested from inside `homeassistant` container (`2.85 MB` `video/mp4`, HTTP 200).
- [x] Home Assistant integrations connected: `mqtt`, `frigate` (all 6 motion/audio binary sensors match YAML verbatim), `telegram_bot`.
- [x] `Advanced Camera Card v8.3.0` installed via HA Marketplace and configured in `baby_monitor.yaml` (`MSE` first for native `AAC` audio + Clips/Recordings/Mute controls).
- [x] Lowered Frigate retention (`motion: 1d`, `detections: 3d`, `alerts: 5d`, `snapshots: 7d`) and `review.alerts.labels` configured for `person`, `crying`, `sobbing`, `scream`.
- [x] HA-configurable Telegram clip tier switches (`Alerts`, `Detections`, `Motion`, `Snapshots`), max duration, cooldown, and test buttons (`Gửi thử Ảnh`, `Gửi thử Clip 15s`) deployed and parsed cleanly.
- [x] Memory Bank initialized in `memory-bank/`.

## Current Status
- `homeassistant`: **Running** (`http://192.168.1.249:8123`)
- `mosquitto`: **Running** (`192.168.1.249:1883`, WS `:9001`)
- `frigate`: **Temporarily stopped** (`Exited`) per user request — resume with `docker compose start frigate`.

## What's Left to Build / Verify
- [ ] Fix Telegram personal `chat_id` (replacing bot ID `8217186277`) in HA **Telegram Bot** `Allowed chat IDs` and `~/sweethome/homeassistant/secrets.yaml`; verify `Gửi thử Ảnh` and `Gửi thử Clip 15s` deliver to Telegram.
- [ ] (Optional hygiene) Rotate Telegram bot token via `@BotFather` if desired.
- [ ] Configure `zalo_bot_token` and `zalo_chat_id` in `~/sweethome/homeassistant/secrets.yaml` and run live test of `homeassistant/scripts/send_zalo.sh`.
- [ ] Start Frigate back up and draw exact `zone: crib` coordinates + motion masks in Frigate UI (`https://192.168.1.249:8971`).
- [ ] Test baby crying detection with audio playback and tune `min_volume` / `filters.crying.threshold` against nursery noise.
- [ ] (Optional) Add ONVIF integration (local PTZ) and single `Imou Life` integration (Privacy Mode switch → `input_text.imou_privacy_entity`).
- [ ] Buy `SHT41` (or `SHT31`/`BME280`), wire to ESP32 DevKit, flash `esphome/crib-sensor.yaml`, and confirm HA entity IDs in `baby_environment.yaml`.
- [ ] Configure router DHCP Reservation for `192.168.1.249` (Mac Mini) and `192.168.1.194` (IMOU camera).
- [ ] (Future optional) Add `HLK-LD2410C` mmWave radar to ESP32 for true in-crib presence / breathing micro-motion, or Vision AI posture verification.

## Known Issues
- **IMOU RTSP hang:** Camera can accept TCP `554` and send 0 bytes (`i/o timeout`); resolved by disabling Privacy Mode or rebooting the camera.
- **Mac Mini disk space:** ~`17 GB` free (`92%` used); retention lowered to reduce growth, continue monitoring `docker/frigate/storage/`.
- **Test clip button timing:** Wait ~30s after starting Frigate before testing `Gửi thử Clip 15s` so segments exist on disk.
- **Unverified `telegram_bot` delivery:** End-to-end delivery pending user updating `chat_id` from bot ID to personal/group ID.

## Evolution of Project Decisions
- **Dropped mmWave (`LD2410C`) from v1** to save cost; compensated with IMOU video/audio + manual mute / 15m snooze / optional Privacy Mode instead of relying on `person = off`.
- **Dropped `ffmpeg` AAC transcoding in `go2rtc`** after probing native `AAC` on both IMOU streams.
- **Switched from HACS manual install to HA built-in Marketplace** upon discovering HA `2026.12.3` absorbed HACS.
- **Switched Frigate retention from `14d` to `1d/3d/5d/7d`** after checking real storage (`1.0 GB` in 1 night) and disk headroom (`17 GB` free).
- **Moved Frigate host port `5000` → `5001`** to coexist with macOS AirPlay Receiver.
