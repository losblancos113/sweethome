# Project Brief — SweetHome Baby Monitor

## Overview
Personal, **local-first** smart home baby monitoring system built around **Home Assistant**, **Frigate NVR**, **ESP32 (ESPHome)**, and an existing **IMOU Ranger 2 3MP** IP camera, deployed via **Docker Compose** on a **Mac Mini M2 (Apple Silicon / ARM64)**.

## Core Requirements & Goals
1. **Crib environment monitoring:** Measure temperature and humidity at the baby's crib using an ESP32 DevKit + I2C sensor (recommended: `SHT41`/`SHT40`/`SHT45`, fallback options `SHT31`/`BME280`). Derive Dew Point and comfort level, alert on out-of-range values and sensor disconnects.
2. **Motion & baby state detection (no mmWave in v1):** Maximize the existing IMOU Ranger 2 3MP camera via Frigate NVR (`zone: crib`, motion/person tracking, and local CPU audio classification for `crying`, `sobbing`, `scream`, `cough`, `speech`). Infer states: `tạm_tắt`, `ngủ`, `cựa_quậy`, `thức`, `khóc`.
3. **Multi-channel notifications with media:**
   - **Telegram Bot:** Snapshots with inline action buttons (`Đã xem`, `Tắt 15p`, `Chụp ảnh mới`) plus **HA-configurable video clip tiers** (`alerts`, `detections`, `motion`, `snapshots`, max length & cooldown).
   - **Zalo Bot Platform (`bot-api.zaloplatforms.com`):** Direct `multipart/form-data` image upload via POSIX `sh` + `curl` (no public port exposure needed on Home Assistant).

## Scope Constraints
- **Local-first & privacy:** Video/audio AI runs locally on the Mac Mini; no cloud dependency required for core monitoring.
- **Cost-conscious v1:** Defer mmWave radar (`HLK-LD2410C`) and Vision AI until needed; leverage the owned IMOU Ranger 2 3MP first.
- **Safety disclaimer:** System assists monitoring only — does **not** replace certified medical devices or adult supervision.
- **Security:** Never commit real credentials/tokens (`docker/.env`, `esphome/secrets.yaml`, `homeassistant/secrets.yaml`, `docker/frigate/data/`, runtime DB/recordings).

## Source of Truth
- Git repository: `git@github.com:losblancos113/sweethome.git` (branch `main`).
- Full roadmap & BOM: `docs/plan.md`.
- Setup guide: `README.md`.
- Hardware wiring: `docs/wiring_diagram.md`.
