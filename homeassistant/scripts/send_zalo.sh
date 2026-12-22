#!/bin/sh
# =============================================================================
# Gửi ảnh local + caption tới Zalo Bot Platform (multipart/form-data)
# Viết bằng POSIX sh để chạy trực tiếp trong container Home Assistant (Alpine).
# Không cần mở port Home Assistant ra Internet.
#
# Tham số:
#   $1: BOT_TOKEN
#   $2: CHAT_ID (cá nhân hoặc nhóm gia đình)
#   $3: IMAGE_PATH (JPEG/PNG/WebP, khuyến nghị < 2MB, tối đa 10MB)
#   $4: CAPTION (tùy chọn, dùng --form-string để tránh curl diễn giải ký tự @)
# =============================================================================

set -eu

BOT_TOKEN="${1:-}"
CHAT_ID="${2:-}"
IMAGE_PATH="${3:-}"
CAPTION="${4:-}"

if [ -z "$BOT_TOKEN" ] || [ -z "$CHAT_ID" ] || [ -z "$IMAGE_PATH" ]; then
  echo "[send_zalo] Thiếu tham số bắt buộc." >&2
  exit 1
fi

if [ ! -f "$IMAGE_PATH" ]; then
  echo "[send_zalo] Không tìm thấy file ảnh: $IMAGE_PATH" >&2
  exit 1
fi

URL="https://bot-api.zaloplatforms.com/bot${BOT_TOKEN}/sendPhoto"

RESPONSE="$(curl -sS --fail-with-body \
  --retry 2 --retry-delay 2 --max-time 25 \
  -X POST "$URL" \
  -F "chat_id=${CHAT_ID}" \
  --form-string "caption=${CAPTION}" \
  -F "photo=@${IMAGE_PATH}")"

echo "[send_zalo] Phản hồi: $RESPONSE"

if ! printf '%s' "$RESPONSE" | grep -q '"ok"[[:space:]]*:[[:space:]]*true'; then
  echo "[send_zalo] Zalo API trả về lỗi: $RESPONSE" >&2
  exit 2
fi
