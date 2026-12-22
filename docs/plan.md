# Kế hoạch xây dựng hệ thống Smart Home theo dõi em bé (`sweethome`)

> [!IMPORTANT]
> **Nguyên tắc thiết kế:** Local-first (ưu tiên xử lý nội bộ để bảo vệ quyền riêng tư và hoạt động cả khi mất Internet), dễ bảo trì, không phụ thuộc cloud của camera, và có cảnh báo đa kênh kèm cơ chế chống spam. Hệ thống này **hỗ trợ theo dõi**, không thay thế thiết bị y tế chuyên dụng hay sự giám sát trực tiếp của người lớn.

---

## 1. Kiến trúc tổng thể

```mermaid
flowchart LR
    subgraph Crib["Khu vực cũi em bé"]
        ESP["ESP32 (ESPHome)"]
        SHT["Cảm biến SHT41/SHT31<br/>(Nhiệt độ, Độ ẩm)"]
        CAM["IMOU Ranger 2 3MP<br/>(RTSP kép + Mic + PTZ + Privacy)"]
        SHT -->|I2C| ESP
    end

    subgraph Server["Máy chủ nội bộ (Mini PC / RPi 4-5)"]
        HA["Home Assistant"]
        MQTT["Mosquitto MQTT Broker"]
        GO2RTC["go2rtc<br/>(Transcode audio AAC)"]
        FRIGATE["Frigate NVR<br/>(Zone cũi, Motion/Person & Audio YAMNet)"]
        SM["Logic Máy trạng thái<br/>(Ngủ / Cựa quậy / Thức / Khóc)"]
        SCRIPT["Script gửi Zalo<br/>(curl multipart/form-data)"]
    end

    subgraph Notify["Kênh thông báo"]
        TG["Telegram Bot<br/>(Ảnh + nút tương tác)"]
        ZL["Zalo Bot Platform<br/>(Ảnh + caption)"]
        LOCAL["Cảnh báo tại nhà<br/>(Đèn / Loa / App HA)"]
    end

    ESP -->|Native API / MQTT| HA
    CAM -->|RTSP Main/Sub + Mic| GO2RTC --> FRIGATE
    CAM -.->|ONVIF PTZ / Privacy| HA
    FRIGATE -->|Events / Sensors| MQTT
    MQTT --> HA
    HA --> SM
    SM --> TG
    SM --> SCRIPT --> ZL
    SM --> LOCAL
```

---

## 2. Danh sách phần cứng đề xuất (BOM)

Giá tham khảo tại Việt Nam (có thể thay đổi theo shop):

| Hạng mục | Phương án Tiết kiệm | Phương án Khuyến nghị (Ổn định) | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Máy chủ HA + Frigate** | Raspberry Pi 4 (4GB) + SSD | Mini PC Intel N100 (8–16GB RAM, SSD 256GB+) | N100 chạy Frigate + Audio AI mượt, dư sức mở rộng thêm nhiều camera |
| **Vi điều khiển** | ESP32-WROOM / ESP32-C3 | ESP32-S3 DevKitC | Nguồn 5V/2A ổn định, hạn chế nhiễu ADC/Wi-Fi |
| **Nhiệt độ & Độ ẩm** | SHT30 / SHT31 | **SHT41 / SHT45** (hoặc BME280) | Không nên dùng DHT11/DHT22 vì sai số cao và nhanh trôi |
| **Phát hiện hiện diện/chuyển động** | **Tận dụng sẵn IMOU Ranger 2 3MP** *(zone cũi + motion/person + audio)* | *(Nâng cấp tùy chọn sau)* Thêm **mmWave HLK-LD2410C** nếu cần phát hiện bé nằm yên xuyên chăn | Giai đoạn đầu **không tốn thêm tiền** mua cảm biến chuyển động |
| **Camera cũi (RTSP + Mic)** | **IMOU Ranger 2 3MP** *(đã có sẵn)* | **IMOU Ranger 2 3MP** *(đã có sẵn)* | RTSP port `554`, H.264/H.265, hồng ngoại `850nm` (~10m), PTZ & Privacy Mode |
| **Nguồn & An toàn** | Adapter 5V chính hãng + hộp nhựa in 3D/ABS | Adapter 5V cách ly + UPS mini cho Router & Server | Tuyệt đối tránh sạc nhái kém chất lượng gần cũi |

> [!TIP]
> **Mẹo bố trí phần cứng an toàn cho em bé:**
> - Đặt cảm biến nhiệt/ẩm ngang tầm nệm cũi nhưng **ngoài tầm với của bé**, tránh ánh nắng trực tiếp và tránh luồng gió điều hòa/quạt thổi thẳng vào.
> - Dán băng dính hoặc tắt LED báo trạng thái trên ESP32 và camera để không ảnh hưởng giấc ngủ của bé.
> - Cố định dây nguồn gọn bằng ống gen, cách xa thanh cũi.

---

## 3. Thiết kế chi tiết các chức năng

### 3.1. Đo nhiệt độ, độ ẩm & cảnh báo môi trường cũi
- Đọc dữ liệu SHT41 qua I2C trên ESP32, firmware **ESPHome** (tự động tích hợp vào Home Assistant qua Native API, hỗ trợ cập nhật OTA không cần rút dây).
- Chu kỳ cập nhật: gửi mỗi `30s` hoặc ngay khi thay đổi `>= 0.2°C` / `>= 1% RH` (giúp đồ thị mượt mà không spam database).
- Tính thêm chỉ số dẫn xuất trong HA (Template Sensor): **Điểm sương (Dew Point)** và **Cảnh báo vùng thoải mái** cho bé:
  - Nhiệt độ phòng ngủ bé khuyến nghị (tham khảo chung): ~`20–24°C` (tùy độ tuổi/chăn mặc), cảnh báo nếu `< 19°C` hoặc `> 26°C`.
  - Độ ẩm khuyến nghị: `45–60% RH`, cảnh báo nếu `< 40%` (khô mũi) hoặc `> 70%` (nguy cơ nấm mốc).
- **Tự động hóa nâng cao (tùy chọn mở rộng):** Điều khiển máy tạo ẩm / điều hòa IR để giữ nhiệt ẩm ổn định.

### 3.2. Phát hiện chuyển động & suy luận trạng thái em bé (tối ưu cho IMOU Ranger 2 3MP — chưa dùng mmWave)

Tận dụng tối đa toàn bộ khả năng có sẵn của **IMOU Ranger 2 3MP** qua **3 nguồn tín hiệu (không phát sinh chi phí phần cứng)**:

1. **Lớp 1 — Video kép qua Frigate NVR + `go2rtc` (Local):**
   - `subtype=1` (luồng phụ độ phân giải thấp) → `detect`: vẽ `zone: crib` đúng khung nệm cũi, theo dõi `motion` và đối tượng `person` (tốn rất ít CPU).
   - `subtype=0` (luồng chính 3MP `2304×1296`) → `record` & chụp ảnh snapshot nét gửi Telegram/Zalo.
   - Tắt `Smart Tracking` (tự bám chuyển động) và `Siren` (còi hú) để góc quay luôn khớp với `zone: crib` và không làm bé giật mình.
2. **Lớp 2 — Phân loại âm thanh cục bộ (Frigate Audio Classification / YAMNet):**
   - Dùng `go2rtc` kéo audio RTSP và transcode sang `#audio=aac` (tránh lỗi codec `PCMA/G.711` trên một số firmware Imou).
   - Bật lắng nghe các nhãn: `crying`, `sobbing`, `scream`, `cough`, `speech`.
   - Phơi ra Home Assistant các entity như `binary_sensor.nursery_cam_crying`, `binary_sensor.nursery_cam_speech`, `binary_sensor.nursery_cam_scream`.
3. **Lớp 3 — Tính năng tích hợp của camera IMOU (`ONVIF` / `imou_life` tùy chọn):**
   - **ONVIF (Local):** Lưu & gọi preset góc quay cố định (*Nhìn cũi* / *Toàn phòng*).
   - **Privacy Mode (`imou_life`, chỉ cài 1 bản duy nhất để tránh hết quota API):** Khi bố mẹ bật chế độ riêng tư (camera cụp ống kính & tắt mic), Home Assistant **tự động tạm dừng toàn bộ cảnh báo** thay tã/cho bú mà không cần bấm tay.
   - **Abnormal Sound Alarm (tùy chọn dự phòng):** Có thể dùng làm tín hiệu phụ khi Frigate chưa bắt kịp tiếng ồn đột ngột.

> [!NOTE]
> **Giới hạn khi chưa dùng mmWave (và cách xử lý gọn):** Khi bé ngủ say, nằm yên hoặc đắp chăn kín trong bóng tối, nhận diện `person` của camera có thể tạm tụt về `off`. Do đó **không** nên dùng `person = off` để tự động tắt cảnh báo tiếng khóc — thay vào đó, dùng **nút thủ công / Privacy Mode** khi bế bé ra khỏi phòng, và coi trạng thái `ngủ` là mặc định khi không có chuyển động/âm thanh kéo dài.

#### Máy trạng thái đề xuất (State Machine — bản không mmWave)

Lưu trong `input_select.baby_state` (cập nhật bằng Automation + bộ đếm chống nhiễu `for:`):

| Trạng thái | Điều kiện nhận diện chính | Hành động |
| :--- | :--- | :--- |
| **`tạm_tắt`** | Bật `input_boolean.baby_monitor_mute`, `timer.baby_alert_snooze`, **hoặc** `Privacy Mode` của Imou đang `on` | Tạm dừng toàn bộ cảnh báo cũi (bố mẹ đang bế bé/thay tã/cho bú) |
| **`ngủ`** | Không ở `tạm_tắt`; không `motion` trong `zone: crib` và không có `crying`/`sobbing`/`scream`/`speech` **> 3 phút** | Ghi log thời gian ngủ, thống kê giấc ngủ ngày/đêm |
| **`cựa_quậy`** | Đang `ngủ` và có `motion` trong `zone: crib` thoáng qua (< 45s), không khóc | Chỉ ghi log, **không** gửi thông báo để tránh làm phiền |
| **`thức`** | Không ở `tạm_tắt` và (`motion` trong `zone: crib` kéo dài **> 45s** **hoặc** nghe `speech`/tiếng ê a **> 15s**) mà chưa khóc | Gửi thông báo nhẹ kèm ảnh 3MP (Telegram, tùy chọn Zalo) |
| **`khóc`** | Frigate phát hiện `crying` / `sobbing` / `scream` liên tục **> 5s** (độ tin cậy ≥ 0.7) | **Cảnh báo ưu tiên cao** kèm snapshot 3MP tới cả Telegram & Zalo + nhắc lại nếu sau 2 phút vẫn khóc |

*(Nâng cấp tùy chọn sau này: nếu sau 1–2 tuần chạy thực tế thấy cần biết chính xác hơn lúc nào bé được đặt vào/bế ra khỏi cũi hoặc gửi snapshot kiểm chứng mắt mở/nhắm, tư thế nằm sấp thì mới cân nhắc thêm `LD2410C` hoặc Vision AI.)*

---

### 3.3. Gửi thông báo kèm hình ảnh qua Telegram & Zalo

#### Lưu snapshot an toàn trong Home Assistant
1. Khai báo thư mục cho phép trong `configuration.yaml`:
   ```yaml
   homeassistant:
     allowlist_external_dirs:
       - "/config/www/snapshots"
   ```
2. Trước khi gửi, gọi `camera.snapshot` (hoặc lấy ảnh sự kiện từ Frigate) lưu vào `/config/www/snapshots/baby_latest.jpg` (dưới 2MB, định dạng JPEG).
3. Dọn dẹp định kỳ ảnh cũ (giữ tối đa 7 ngày hoặc ghi đè file `latest` + lưu bản timestamp trong thư mục tạm có cron xóa).

#### Kênh 1: Telegram (Chính — Real-time, tương tác 2 chiều)
- Dùng tích hợp sẵn của Home Assistant (`telegram_bot` + `notify`).
- Ưu điểm: miễn phí, ổn định, gửi ảnh nội bộ không cần public URL, **hỗ trợ nút bấm Inline Keyboard**:
  - `[Đã xem]` — ghi nhận đã xử lý.
  - `[Tắt cảnh báo 15p]` — bật `timer.baby_alert_snooze`.
  - `[Chụp ảnh ngay]` — gọi chụp snapshot mới bất cứ lúc nào.

#### Kênh 2: Zalo (Chia sẻ tiện lợi cho cả gia đình/ông bà)
So sánh 3 hướng tích hợp hiện tại:

| Phương án | Ưu điểm | Nhược điểm | Khuyến nghị |
| :--- | :--- | :--- | :--- |
| **Zalo Bot Platform** (`bot-api.zaloplatforms.com`) | API đơn giản giống Telegram (`sendPhoto`), hỗ trợ upload trực tiếp `multipart/form-data` (tới 10MB, JPEG/PNG/WebP), **không cần mở port HA ra Internet** | Cần tạo bot và lấy `chat_id` người nhận (hỗ trợ cả nhóm chat gia đình) | **Khuyên dùng** |
| **Zalo OA API v2** | Chính thống doanh nghiệp | Phức tạp (2 bước upload lấy `attachment_id`, refresh access token liên tục), hạn mức/chính sách tin nhắn template siết chặt (2026) | Chỉ dùng nếu đã có sẵn OA |
| Thư viện không chính thức (`zlapi`) | Dùng nick cá nhân | Rủi ro bị khóa tài khoản Zalo cá nhân, hay gãy khi Zalo đổi web API | **Không khuyến nghị** |

- Cách triển khai khuyến nghị cho Zalo: dùng `shell_command` (hoặc script Python nhỏ) gọi `curl -F` upload thẳng ảnh local `/config/www/snapshots/baby_latest.jpg` kèm `caption` tiếng Việt (nhiệt độ, độ ẩm, trạng thái bé, thời gian).
- Thêm **cơ chế chống spam (Cooldown)**:
  - `khóc`: tối đa 1 lần / 60s (nếu vẫn khóc thì nhắc lại sau 2 phút).
  - `thức`: tối đa 1 lần / 5 phút.
  - `nhiệt độ / độ ẩm vượt ngưỡng`: tối đa 1 lần / 30 phút (và gửi 1 tin báo khi đã trở lại bình thường).

---

## 4. Cấu trúc dự án đề xuất (`e:\Coding\iot\sweethome`)

```text
sweethome/
├── docker/
│   ├── docker-compose.yml       # Home Assistant, Mosquitto, Frigate
│   ├── mosquitto/config/
│   └── frigate/config.yml       # Camera RTSP, zone cũi, audio YAMNet
├── esphome/
│   ├── crib-sensor.yaml         # ESP32 + SHT41/SHT31 (sẵn sàng mở rộng LD2410C sau)
│   └── secrets.yaml.example     # Mẫu biến bí mật (không commit secrets thật)
├── homeassistant/
│   ├── configuration.yaml
│   ├── packages/
│   │   ├── baby_environment.yaml # Template Dew Point, cảnh báo nhiệt/ẩm
│   │   ├── baby_state.yaml       # input_select, automation máy trạng thái
│   │   └── baby_notify.yaml      # Telegram, Zalo shell_command, cooldown
│   ├── dashboards/
│   │   └── baby_monitor.yaml     # Dashboard theo dõi trực quan trên điện thoại/tablet
│   └── scripts/
│       └── send_zalo.sh          # Script curl multipart/form-data + retry + log
├── docs/
│   └── wiring_diagram.md        # Sơ đồ nối dây ESP32 ↔ SHT41/SHT31
└── .gitignore                   # Bỏ qua secrets.yaml, .env, ảnh snapshot
```

---

## 5. Lộ trình triển khai (5 giai đoạn)

| Giai đoạn | Mục tiêu | Công việc chính | Tiêu chí hoàn thành | Thời lượng ước tính |
| :--- | :--- | :--- | :--- | :--- |
| **GĐ 1: Hạ tầng cốt lõi** | Dựng server nội bộ chạy ổn định | Cài Docker / HA OS + Mosquitto MQTT + Frigate NVR; cấu hình mạng LAN IP tĩnh & backup tự động | Truy cập được HA & Frigate nội bộ, MQTT kết nối xanh | 1 buổi tối |
| **GĐ 2: Node cảm biến cũi (ESP32)** | Đo nhiệt độ, độ ẩm | Nối dây SHT41/SHT31 (I2C) vào ESP32; nạp firmware ESPHome; lắp hộp an toàn ngoài tầm với của bé | Nhiệt/ẩm sai số < ±0.5°C, gửi dữ liệu ổn định mỗi 30s (hoặc khi đổi ≥ 0.2°C / 1% RH) | 1 buổi |
| **GĐ 3: Camera IMOU & Frigate Audio** | Phát hiện chuyển động + tiếng khóc | Lấy RTSP (`subtype=0/1`) + test trên VLC; cấu hình `go2rtc` (`#audio=aac`), `zone: crib` và `audio.listen: [crying, sobbing, scream, cough, speech]`; tùy chọn thêm `imou_life` để lấy Privacy Mode / Abnormal Sound | Chụp được snapshot 3MP nét ngày/đêm; thử phát tiếng em bé khóc (video test) → sensor `crying` bật `on` trong < 5s | 1–2 ngày |
| **GĐ 4: Logic trạng thái & Thông báo** | Hoàn thiện vòng lặp cảnh báo | Tạo State Machine (`tạm_tắt`, `ngủ`, `cựa_quậy`, `thức`, `khóc`); cấu hình Telegram (có nút inline `Tắt 15p`, `Chụp ảnh`) & Zalo Bot; bật cooldown & thống kê giấc ngủ | Khi thử nghiệm các kịch bản, cả Telegram và Zalo đều nhận được ảnh 3MP + caption chính xác, không bị spam | 1–2 ngày |
| **GĐ 5: Tinh chỉnh & Mở rộng** | Ổn định thực tế & nâng cao | Theo dõi 1 tuần thực tế để hiệu chỉnh ngưỡng `crying` (tránh nhiễu tiếng TV/quạt/nhiễu trắng); thêm cảnh báo mất kết nối (offline); tùy chọn Vision AI kiểm chứng tư thế ngủ hoặc điều khiển điều hòa/máy tạo ẩm | Tỷ lệ báo giả thấp trong 7 ngày liên tục, người nhà dùng dễ dàng qua dashboard & Zalo | Liên tục |

---

## 6. Rủi ro thường gặp & Cách khắc phục

| Rủi ro | Nguyên nhân | Cách khắc phục |
| :--- | :--- | :--- |
| **Báo khóc giả (False Positive)** | Tiếng ồn trắng (white noise), TV, chó sủa, quạt gió | Tăng ngưỡng `thresholds.crying` (ví dụ `0.7–0.8`), yêu cầu duy trì `for: 00:00:05`, không đặt camera sát loa white noise |
| **Không nhận diện tiếng khóc** | Camera nén audio không chuẩn / mic yếu / FFmpeg lỗi decode | Kiểm tra log Frigate xem codec audio có decode thành công không (ưu tiên `AAC`), bật `debug` tạm thời để test |
| **Báo chuyển động giả trong cũi** | Camera tự xoay (Smart Tracking), rèm bay hoặc thay đổi ánh sáng/đèn phòng | Tắt `Smart Tracking`, vẽ `zone: crib` chặt trong khung nệm cũi, bật `motion` mask cho vùng rèm/quạt |
| **Cảnh báo nhầm khi bế bé/thay tã** | Chưa có mmWave để tự biết lúc bé rời cũi | Dùng công tắc `Privacy Mode` (cụp ống kính là HA tự vào `tạm_tắt`) hoặc nút inline `Tắt cảnh báo 15p` trên Telegram |
| **Đèn hồng ngoại `850nm` chói bé** | Chấm đỏ mờ của Ranger 2 khi phòng tối đen | Lắp camera cách cũi `1.5–2m`, góc cao nhìn chéo xuống (không dí sát mặt bé) |
| **Zalo gửi lỗi / hết hạn token** | Ảnh quá nặng, sai định dạng, lỗi mạng tạm thời | Resize/nén JPEG < 1–2MB, script có retry 2 lần + **fallback luôn gửi sang Telegram** nếu Zalo lỗi |
| **Mất điện / rớt Wi-Fi / treo ESP32** | Sự cố nguồn hoặc mạng | Dùng IP tĩnh + Watchdog trên ESPHome + Automation HA cảnh báo khi sensor `unavailable` quá 3 phút; cân nhắc UPS mini |
| **Ảnh hưởng quyền riêng tư** | Mở port HA ra ngoài hoặc dùng camera cloud | Dùng Tailscale/Cloudflare Tunnel thay vì port-forward; đặt camera trong VLAN IoT chặn Internet ra ngoài |

---

## 7. Checklist trước khi bắt tay vào code & cấu hình

- [ ] Chốt phần cứng còn lại: bạn chạy **Home Assistant OS** hay **Docker Compose**, dùng cảm biến nhiệt ẩm nào (`SHT41`/`SHT31`/`BME280`/`DHT22`), và xác nhận lấy được luồng RTSP từ **IMOU Ranger 2 3MP** bằng VLC.
- [ ] Xác định mạng nội bộ: dải IP, vị trí ổ cắm, cường độ Wi-Fi tại cũi bé.
- [ ] Tạo Telegram Bot (`@BotFather`) và lấy `chat_id`.
- [ ] Tạo Zalo Bot trên Zalo Bot Platform (`bot-api.zaloplatforms.com`), lưu token & `chat_id` (nhóm gia đình hoặc cá nhân).
- [ ] Thiết lập `.gitignore` để không bao giờ đẩy token, mật khẩu Wi-Fi hay ảnh chụp em bé lên Git.
