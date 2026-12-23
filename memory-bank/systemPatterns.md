# System Patterns — SweetHome

## Architecture Overview
```text
[Crib Area]
  IMOU Ranger 2 3MP (192.168.1.194)
    ├── RTSP subtype=0 (HEVC 2304x1296 + native AAC) ──┐
    └── RTSP subtype=1 (H.264 640x480 + native AAC)  ──┼──► go2rtc (inside Frigate)
  ESP32 DevKit + SHT41/SHT31 (planned, I2C)            │        │
    └── ESPHome Native API ────────────────────┐       │        ▼
                                               │       │  Frigate NVR 0.18.4
                                               │       │  (CPU detect + Audio YAMNet)
                                               ▼       │        │
                                       Home Assistant ◄┴────────┴──► Mosquitto MQTT 2.1.4
                                       (2026.12.3)                   (mosquitto:1883)
                                               │
                     ┌─────────────────────────┼──────────────────────────┐
                     ▼                         ▼                          ▼
              Telegram Bot              Zalo Bot Platform        Advanced Camera Card
         (photo + inline buttons      (POSIX sh + curl -F        (MSE / go2rtc, live AAC
          + configurable MP4 clips)    multipart/form-data)       + Clips / Recordings)
```

## Key Technical Decisions
1. **Docker networking on macOS:** Avoid `network_mode: host` (does not map cleanly to host LAN on Docker Desktop for macOS). Services bind `0.0.0.0` with explicit ports and talk internally via Docker DNS (`mosquitto`, `http://frigate:5000`). Host port `5000` is remapped to **`5001:5000`** due to macOS AirPlay Receiver (`ControlCenter`).
2. **Single RTSP pull via `go2rtc`:** `imou_crib_main` and `imou_crib_sub` are pulled natively with no ffmpeg transcode layer (IMOU already outputs native `AAC` on both streams).
3. **Frigate `review` severity alignment:**
   - `alerts`: `person`, `crying`, `sobbing`, `scream` (`retain: 5d, mode: all`).
   - `detections`: `cough`, `speech` (`retain: 3d, mode: all`).
   - `motion`: pixel motion only (`1d`).
   - `snapshots`: `7d`.
4. **Baby state machine (`homeassistant/packages/baby_state.yaml`):**
   - States in `input_select.baby_state`: `tạm_tắt`, `ngủ`, `cựa_quậy`, `thức`, `khóc`.
   - Without mmWave, **never** auto-suppress crying alerts based on `person = off`; pause alerts only via `binary_sensor.em_be_dang_tam_tat_theo_doi` (manual mute, 15m snooze timer, or optional IMOU Privacy Mode switch).
5. **User-configurable Telegram clips (`homeassistant/packages/baby_clips.yaml`):**
   - Independent `input_boolean` switches: `tg_clip_alerts`, `tg_clip_detections`, `tg_clip_motion`, `tg_send_snapshots`.
   - Tunables: `tg_clip_max_seconds` (10–60s, default 20s) and `tg_clip_cooldown` (30–600s, default 60s).
   - `alerts`/`detections` trigger on MQTT `frigate/reviews` (`type: end`); `motion` triggers on `binary_sensor.nursery_cam_motion` (`for: 8s`).
   - Clip fetcher (`scripts/fetch_frigate_clip.sh`) pulls `http://frigate:5000/api/nursery_cam/start/<S>/end/<E>/clip.mp4`, validates `10 KB < size < 45 MB` (Telegram limit 50 MB).
   - Manual test clip button offsets window `NOW-45` → `NOW-30` to ensure Frigate segments are flushed.
6. **Alpine-compatible shell scripts:** Both `send_zalo.sh` and `fetch_frigate_clip.sh` use pure **POSIX `#!/bin/sh`** (no bashisms) and are committed with `eol=lf` (`.gitattributes`) and mode `100755`.
7. **Zalo fallback:** If `shell_command.send_zalo_photo` fails (`returncode != 0`), HA posts an error notice to Telegram so alerts are never silently lost.

## Critical File Layout
- `docker/docker-compose.yml` — Services, ports, mounts (`./frigate/data:/config`, `./frigate/config.yml:/config/config.yml:ro`, `./frigate/storage:/media/frigate`, `../homeassistant:/config`).
- `docker/frigate/config.yml` — Streams, `640×480` detect, `crib` zone, YAMNet audio labels, retention, `review` labels, `live.streams`.
- `docker/mosquitto/config/mosquitto.conf` — Anonymous LAN MQTT on `1883` / WS `9001`.
- `esphome/crib-sensor.yaml` — `sht4x` default + commented `sht3xd` / `bme280_i2c` blocks.
- `homeassistant/configuration.yaml` — Packages loader, `allowlist_external_dirs`, YAML dashboard `baby-monitor`, `shell_command`.
- `homeassistant/packages/` — `baby_environment.yaml`, `baby_state.yaml`, `baby_notify.yaml`, `baby_clips.yaml`.
- `homeassistant/dashboards/baby_monitor.yaml` — YAML-mode Lovelace dashboard (`"Em bé"`).
- `homeassistant/scripts/` — `send_zalo.sh`, `fetch_frigate_clip.sh`.

## Known Entity IDs (Verified Live)
- Camera: `camera.nursery_cam`
- Frigate binary sensors: `binary_sensor.nursery_cam_motion`, `binary_sensor.nursery_cam_crying_sound`, `binary_sensor.nursery_cam_sobbing_sound`, `binary_sensor.nursery_cam_scream_sound`, `binary_sensor.nursery_cam_speech_sound`, `binary_sensor.nursery_cam_cough_sound`
- ESPHome (expected, verify after flashing): `sensor.cam_bien_cui_em_be_nhiet_do_cui`, `sensor.cam_bien_cui_em_be_do_am_cui`, `binary_sensor.cam_bien_cui_em_be_trang_thai_ket_noi`
