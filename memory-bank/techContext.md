# Tech Context — SweetHome

## Infrastructure & Hardware
- **Host server:** Mac Mini M2 (`Hoangs-Mac-mini.local`, `arm64`, macOS `26.4`, current LAN IP `192.168.1.249`, `sleep 0` enabled).
  - SSH shortcut from Windows workstation: `ssh macmini`.
  - Docker CLI path (non-login SSH): `/Applications/Docker.app/Contents/Resources/bin/docker`.
  - Docker `29.10.2`, Docker Compose `v5.8.1`, Homebrew at `/opt/homebrew/bin/brew`.
  - Disk: `228 Gi` total, ~`17 Gi` available (`92%` used as of 2026-12-23).
- **Camera:** IMOU Ranger 2 3MP (`IPC-A32EP` / `IPC-A32EP-L`), LAN IP `192.168.1.194`, port `554` (RTSP), IR `850nm`.
  - Main (`subtype=0`): `HEVC 2304×1296` + `AAC`.
  - Sub (`subtype=1`): `H.264 640×480` + `AAC`.
- **Microcontroller (owned):** ESP32 DevKit (`esp32dev`, Wi-Fi + Bluetooth).
- **Temp/Humidity sensor (not yet purchased):** Recommended `SHT41`/`SHT40`/`SHT45` (I2C `0x44`, `GPIO21`/`GPIO22`, `3V3`/`GND`).

## Software Stack & Versions
- **Home Assistant:** `ghcr.io/home-assistant/home-assistant:stable` (`2026.12.3`), port `8123`.
  - Built-in **Marketplace** replaces HACS (`2026.11+`).
  - Installed custom integration: `custom_components/frigate` (from `blakeblackshear/frigate-hass-integration`).
  - Installed Marketplace card: `Advanced Camera Card v8.3.0` at `/local/community/advanced-camera-card/advanced-camera-card.js?v=394082552-v8.3.0`.
- **Frigate NVR:** `ghcr.io/blakeblackshear/frigate:stable` (`0.18.4`), CPU detector (~`15–22 ms` inference on M2), built-in `go2rtc 1.9.14` + YAMNet audio classification.
  - Ports: UI HTTPS `8971`, API host `5001` (container `5000`), RTSP `8554`, WebRTC `8555/tcp+udp`.
- **Mosquitto MQTT:** `eclipse-mosquitto:2` (`2.1.4`), ports `1883` and `9001` (WS), `allow_anonymous true`.
- **ESPHome:** Flash directly from macOS host (`pipx install esphome && esphome run esphome/crib-sensor.yaml`) to avoid USB passthrough into Docker.
- **Notifications:** Telegram Bot (`polling` mode via HA UI integration) + Zalo Bot Platform (`https://bot-api.zaloplatforms.com/bot<TOKEN>/sendPhoto`).

## Development Workflow
1. Edit configs locally in `e:\Coding\iot\sweethome` (Windows).
2. Validate YAML with Python `yaml.SafeLoader` (custom constructors for `!secret`, `!include_dir_named`, `!include`) and verify LF endings on `*.sh`.
3. Commit & push to `git@github.com:losblancos113/sweethome.git` (`main`).
   - Repo-local git author: `losblancos113` / `losblancos113@users.noreply.github.com`.
4. Pull on Mac Mini (`cd ~/sweethome && git pull origin main`), recreate/restart affected container (`docker compose up -d --force-recreate frigate` when `.env` changes; `docker compose restart <svc>` otherwise).

## Technical Constraints & Gotchas
- **macOS AirPlay conflict:** Port `5000` is occupied by `ControlCenter`; never bind host port `5000`.
- **Docker Desktop reboot:** If Mac Mini restarts and Docker Desktop isn't auto-started, `open -a Docker` is required before Compose works.
- **Frigate persistent state:** `./frigate/data:/config` must stay mounted or Frigate regenerates `frigate.db` and its random `admin` password on every recreate.
- **Secret files (gitignored):** `docker/.env`, `esphome/secrets.yaml`, `homeassistant/secrets.yaml`. Never commit or echo values in logs/chat.
- **Git line endings:** `.gitattributes` enforces `eol=lf` for `*`, `*.sh`, `*.yml`, `*.yaml`, `*.conf`, `*.md`.
- **Windows PowerShell + SSH:** Avoid double quotes inside single-quoted `ssh macmini '...'` strings (PowerShell strips inner quotes).
- **Frigate recording timestamps:** Folders under `docker/frigate/storage/recordings/` use **UTC**, not `Asia/Ho_Chi_Minh`.
