# SweetHome — Hệ thống theo dõi em bé (Mac Mini M2 + IMOU Ranger 2 + ESP32)

Hệ thống Smart Home **local-first** chạy bằng Docker Compose trên **Mac Mini M2 (ARM64)**:
- **Đo nhiệt độ & độ ẩm cũi:** ESP32 DevKit + cảm biến `SHT41` (hoặc `SHT31`/`BME280`) chạy **ESPHome**.
- **Phát hiện chuyển động & tiếng khóc:** Tận dụng tối đa **IMOU Ranger 2 3MP** qua **Frigate NVR + `go2rtc` (`#audio=aac`) + Audio YAMNet** (`crying`, `sobbing`, `scream`, `cough`, `speech`), tùy chọn **ONVIF PTZ** và **Privacy Mode** (`imou_life`).
- **Thông báo kèm ảnh 3MP:** **Telegram Bot** (có nút bấm tương tác `Đã xem`, `Tắt 15p`, `Chụp ảnh mới`) và **Zalo Bot Platform** (`bot-api.zaloplatforms.com`, upload trực tiếp không cần mở port HA).

> Hệ thống chỉ hỗ trợ theo dõi, **không** thay thế thiết bị y tế chuyên dụng hay sự giám sát trực tiếp của người lớn.

---

## 1. Cấu trúc thư mục

```text
sweethome/
├── docker/
│   ├── docker-compose.yml       # Mosquitto + Frigate + Home Assistant (Mac Mini M2)
│   ├── .env.example             # Biến môi trường IMOU / MQTT
│   ├── mosquitto/config/
│   └── frigate/config.yml       # go2rtc (AAC), zone: crib, audio YAMNet
├── esphome/
│   ├── crib-sensor.yaml         # ESP32 DevKit + SHT41 (có sẵn block SHT31/BME280)
│   └── secrets.yaml.example
├── homeassistant/
│   ├── configuration.yaml
│   ├── secrets.yaml.example
│   ├── packages/
│   │   ├── baby_environment.yaml # Nhiệt/ẩm, điểm sương, mức thoải mái, cảnh báo offline
│   │   ├── baby_state.yaml       # Máy trạng thái (tạm_tắt/ngủ/cựa_quậy/thức/khóc)
│   │   └── baby_notify.yaml      # Telegram + Zalo + xử lý nút bấm inline
│   ├── dashboards/
│   │   └── baby_monitor.yaml     # Dashboard "Em bé" trên sidebar HA
│   ├── scripts/
│   │   └── send_zalo.sh          # Script POSIX sh gửi multipart/form-data tới Zalo
│   └── www/snapshots/
└── docs/
    └── wiring_diagram.md        # Sơ đồ nối dây ESP32 ↔ SHT41/SHT31/BME280
```

---

## 2. Hướng dẫn chạy trên Mac Mini M2 (từng bước)

### Bước 1: Chuẩn bị file bí mật (Secrets)

```bash
cd sweethome
cp docker/.env.example docker/.env
cp esphome/secrets.yaml.example esphome/secrets.yaml
cp homeassistant/secrets.yaml.example homeassistant/secrets.yaml
chmod +x homeassistant/scripts/send_zalo.sh
```

Điền thông tin thật vào 3 file vừa tạo (các file này đã được `.gitignore` chặn):
1. `docker/.env`: IP tĩnh của camera **IMOU Ranger 2 3MP** và **Safety Code** (mã in ở tem đáy camera; nếu có `@`, `:`, `/` hãy URL-encode).
2. `homeassistant/secrets.yaml`: `telegram_chat_id`, `zalo_bot_token`, `zalo_chat_id`.
3. `esphome/secrets.yaml`: Wi-Fi 2.4GHz, `api_encryption_key` (tạo bằng `python3 -c "import os,base64; print(base64.b64encode(os.urandom(32)).decode())"`).

### Bước 2: Test luồng RTSP của IMOU Ranger 2 trước khi chạy Frigate

Mở VLC → *Open Network Stream* và thử 2 URL sau:
- Luồng chính (3MP): `rtsp://admin:<SAFETY_CODE>@<CAMERA_IP>:554/cam/realmonitor?channel=1&subtype=0`
- Luồng phụ (detect): `rtsp://admin:<SAFETY_CODE>@<CAMERA_IP>:554/cam/realmonitor?channel=1&subtype=1`

*(Nhớ tắt **Smart Tracking** và **Siren** trong app Imou Life để giữ góc nhìn khớp `zone: crib` và tránh làm bé giật mình.)*

### Bước 3: Khởi động Docker Compose

Cài **Docker Desktop cho Mac (Apple Silicon)**, sau đó chạy:

```bash
cd docker
docker compose up -d
```

Truy cập:
- **Home Assistant:** `http://localhost:8123` (hoặc `http://<IP_MAC_MINI>:8123`)
- **Frigate Web UI:** `https://localhost:8971` (chấp nhận cảnh báo self-signed cert ở lần mở đầu tiên)

> **Lưu ý Docker Desktop trên macOS:** Vì macOS không hỗ trợ `network_mode: host` giống Linux, auto-discovery (mDNS) có thể không tự hiện thiết bị — chỉ cần **nhập thẳng IP** khi thêm tích hợp ESPHome/MQTT/Frigate/ONVIF (`mosquitto` cho HA, `http://frigate:5000` cho Frigate integration).

### Bước 4: Cấu hình tích hợp trong Home Assistant UI

Vào **Settings → Devices & services → Add Integration**:
1. **MQTT:** Broker = `mosquitto`, Port = `1883`.
2. **Frigate** *(cài qua HACS trước)*: URL = `http://frigate:5000`.
3. **Telegram Bot:** dán token từ `@BotFather`, chọn chế độ *Polling*.
4. **ESPHome:** nhập IP tĩnh của bo `crib-sensor` (hoặc `crib-sensor.local`).
5. **ONVIF** *(tùy chọn điều khiển xoay PTZ local)*: nhập IP camera IMOU + tài khoản `admin` / `Safety Code`.
6. **Imou Life** *(tùy chọn Privacy Mode — chỉ cài **1 bản** duy nhất: Official Imou **hoặc** HACS `Imou Life Official`)*: sau khi thêm xong, copy entity ID công tắc Privacy Mode dán vào helper `input_text.imou_privacy_entity` trên HA.

### Bước 5: Nạp firmware ESPHome lên ESP32 DevKit

Trên Mac Mini M2 (cách gọn nhất, không cần passthrough USB vào Docker):
```bash
pipx install esphome
esphome run esphome/crib-sensor.yaml
```
(Xem sơ đồ nối dây tại [`docs/wiring_diagram.md`](docs/wiring_diagram.md).)

Sau khi ESP32 lên online, mở **Developer Tools → States** trong HA kiểm tra lại tên chính xác của 3 entity:
- `sensor.cam_bien_cui_em_be_nhiet_do_cui`
- `sensor.cam_bien_cui_em_be_do_am_cui`
- `binary_sensor.cam_bien_cui_em_be_trang_thai_ket_noi`

Nếu tên thực tế khác đôi chút, cập nhật lại trong `homeassistant/packages/baby_environment.yaml`.

### Bước 6: Kéo lại tọa độ vùng cũi & kiểm tra tiếng khóc

1. Mở **Frigate UI (`https://localhost:8971`) → Settings → Masks & Zones**, vẽ lại `zone: crib` đúng lòng nệm cũi rồi cập nhật vào `docker/frigate/config.yml`.
2. Mở loa điện thoại phát thử video *baby crying* gần cũi → kiểm tra `binary_sensor.nursery_cam_crying_sound` bật `on` trong vòng vài giây và cả **Telegram + Zalo** đều nhận được ảnh 3MP kèm thông số nhiệt ẩm.
3. Nếu hay bị báo giả (quạt/white noise), tăng `filters.crying.threshold` lên `0.75–0.85` hoặc tăng `min_volume` lên `600–800`.
4. Nếu Mac Mini M2 hay ngủ (Sleep), vào **System Settings → Energy** bật *Prevent automatic sleeping when the display is off* để hệ thống chạy 24/7.
