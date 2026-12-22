# Sơ đồ nối dây: ESP32 DevKit ↔ Cảm biến nhiệt độ/độ ẩm (I2C)

Áp dụng chung cho **SHT41 / SHT40 / SHT45**, **SHT31 / SHT30** và **BME280** (chuẩn 3.3V, 4 chân).

## Bảng chân nối

| Chân cảm biến | Chân trên ESP32 DevKit | Màu dây gợi ý | Ghi chú |
| :--- | :--- | :--- | :--- |
| **`VIN` / `VCC`** | **`3V3`** | Đỏ | Dùng nguồn **3.3V** (an toàn nhất cho module không có mạch hạ áp) |
| **`GND`** | **`GND`** | Đen | Nối mass chung |
| **`SDA`** | **`GPIO21` (`D21`)** | Xanh lá | Dữ liệu I2C |
| **`SCL`** | **`GPIO22` (`D22`)** | Vàng | Xung nhịp I2C |

```text
  [ESP32 DevKit]                [SHT41 / SHT31 / BME280]
   3V3  ----------------------------> VIN / VCC
   GND  ----------------------------> GND
   GPIO21 (D21) --------------------> SDA
   GPIO22 (D22) --------------------> SCL
```

## Kiểm tra địa chỉ I2C khi nạp lần đầu

- **SHT4x (SHT40/SHT41/SHT45):** `0x44` (một số bản hiếm là `0x45`)
- **SHT3x (SHT30/SHT31):** `0x44` (chân ADDR nối GND) hoặc `0x45` (ADDR nối VCC)
- **BME280:** `0x76` hoặc `0x77`

Trong `crib-sensor.yaml` đã bật `scan: true`, nên ngay khi mở log ESPHome bạn sẽ thấy dòng:
`Found i2c device at address 0x44`.

## Lưu ý lắp đặt an toàn quanh cũi em bé

1. **Cách xa mặt bo ESP32 3–5cm** (dùng dây jumper dài hoặc gắn cảm biến ra ngoài khe thoáng của vỏ hộp) vì chip ESP32 tỏa nhiệt nhẹ (~1–2°C) sẽ làm sai số đo nếu đặt sát.
2. **Dùng nguồn 5V/2A chính hãng** (củ sạc điện thoại uy tín), đi dây gọn ngoài tầm với của bé.
3. **Che đèn LED đỏ báo nguồn trên ESP32** bằng băng dính đen để phòng tối hoàn toàn khi bé ngủ.
4. **Tránh đặt sát cửa gió điều hòa, quạt, cửa sổ có nắng chiếu trực tiếp** để số đo phản ánh đúng vùng không khí bé nằm.
