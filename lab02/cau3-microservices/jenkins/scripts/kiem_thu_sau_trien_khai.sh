#!/usr/bin/env bash
set -euo pipefail

url="${APP_URL:-http://localhost:30080}"
dat=0
truot=0

kiem_tra() {
  local ten="$1" mong_doi="$2" thuc_te="$3"
  if [ "$mong_doi" = "$thuc_te" ]; then
    echo "[PASS] $ten (HTTP $thuc_te)"
    dat=$((dat + 1))
  else
    echo "[FAIL] $ten: mong doi $mong_doi, nhan $thuc_te"
    truot=$((truot + 1))
  fi
}

ma_http() {
  curl -s -o /dev/null -w '%{http_code}' "$@" || true
}

for _ in $(seq 1 30); do
  if curl -fs "$url/health" >/dev/null; then
    break
  fi
  sleep 2
done

kiem_tra "cong-vao /health" 200 "$(ma_http "$url/health")"
kiem_tra "san-pham qua cong-vao" 200 "$(ma_http "$url/san-pham")"
kiem_tra "lay san pham khong ton tai" 404 "$(ma_http "$url/san-pham/999")"
kiem_tra "tao don hang hop le" 201 "$(ma_http -X POST -H 'Content-Type: application/json' -d '{"ma_san_pham":1,"so_luong":2}' "$url/don-hang")"
kiem_tra "dat san pham het hang" 409 "$(ma_http -X POST -H 'Content-Type: application/json' -d '{"ma_san_pham":4,"so_luong":1}' "$url/don-hang")"
kiem_tra "danh sach don hang" 200 "$(ma_http "$url/don-hang")"
kiem_tra "trang chu" 200 "$(ma_http "$url/")"

echo "Ket qua kiem thu sau trien khai: $dat dat, $truot truot"
[ "$truot" -eq 0 ]
