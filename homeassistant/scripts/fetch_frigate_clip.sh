#!/bin/sh
# =============================================================================
# Tải clip MP4 (hình + tiếng AAC) từ Frigate API về /config/www/snapshots/
# để Home Assistant gửi qua Telegram Bot (telegram_bot.send_video).
#
# Tham số:
#   $1: START_TS (unix epoch seconds, integer)
#   $2: END_TS   (unix epoch seconds, integer)
#   $3: OUT_PATH (mặc định: /config/www/snapshots/clip_latest.mp4)
# =============================================================================

set -eu

START_TS="${1:-}"
END_TS="${2:-}"
OUT_PATH="${3:-/config/www/snapshots/clip_latest.mp4}"

if [ -z "$START_TS" ] || [ -z "$END_TS" ]; then
  echo "[fetch_clip] Thiếu tham số START_TS / END_TS." >&2
  exit 1
fi

URL="http://frigate:5000/api/nursery_cam/start/${START_TS}/end/${END_TS}/clip.mp4"
TMP_PATH="${OUT_PATH}.tmp"

rm -f "$TMP_PATH"

curl -sS --fail-with-body \
  --retry 2 --retry-delay 2 --max-time 45 \
  -o "$TMP_PATH" "$URL"

SIZE="$(wc -c < "$TMP_PATH" | tr -d '[:space:]')"

# File phải lớn hơn 10 KB mới là clip hợp lệ
if [ "$SIZE" -lt 10240 ]; then
  echo "[fetch_clip] Clip quá nhỏ hoặc rỗng (${SIZE} bytes) từ ${URL}" >&2
  rm -f "$TMP_PATH"
  exit 2
fi

# Giới hạn Telegram Bot API là 50 MB -> chặn an toàn ở 45 MB
if [ "$SIZE" -gt 47185920 ]; then
  echo "[fetch_clip] Clip vượt quá 45 MB (${SIZE} bytes), hãy giảm tg_clip_max_seconds." >&2
  rm -f "$TMP_PATH"
  exit 3
fi

mv -f "$TMP_PATH" "$OUT_PATH"
echo "[fetch_clip] OK (${SIZE} bytes): ${OUT_PATH}"
