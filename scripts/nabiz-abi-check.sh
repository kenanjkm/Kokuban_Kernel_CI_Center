#!/usr/bin/env bash
# Nabız: compare the built kernel's exported symbol CRCs with what the device's
# modules expect (vendor_dlkm + system_dlkm + vendor_boot, read from the phone).
# Any missing symbol or CRC mismatch means modules would fail to load -> refuse.
# Usage: nabiz-abi-check.sh <need.txt: "sym 0xcrc"> <vmlinux.symvers> [allow.txt]
# allow.txt: symbol names (one per line, '#' comments) that may mismatch; each is
# reported as IZIN, never silently skipped.
set -euo pipefail
need="$1"; symvers="$2"; allow="${3:-/dev/null}"
[ -s "$need" ] || { echo "ABI: need list missing: $need" >&2; exit 2; }
[ -s "$symvers" ] || { echo "ABI: symvers missing: $symvers" >&2; exit 2; }
[ -r "$allow" ] || { echo "ABI: allow list unreadable: $allow" >&2; exit 2; }

out=$(awk '
  FILENAME==ARGV[1] { if ($0 !~ /^#/ && NF) ok[$1]=1; next }
  FILENAME==ARGV[2] { crc[$2]=$1; next }
  NF<2 { next }
  {
    why=""
    if (!($1 in crc)) why=sprintf("YOK  %s (beklenen %s)", $1, $2)
    else if (crc[$1] != $2) why=sprintf("CRC  %s (beklenen %s, kernel %s)", $1, $2, crc[$1])
    if (why == "") next
    if ($1 in ok) { print "IZIN " why; allowed++ } else { print why; bad++ }
  }
  END { printf "SONUC %d %d\n", bad+0, allowed+0 }
' "$allow" "$symvers" "$need")

printf '%s\n' "$out" | grep -v '^SONUC' | head -60 || true
read -r _ bad allowed <<<"$(printf '%s\n' "$out" | grep '^SONUC')"
total=$(wc -l < "$need")
if [ "$bad" -eq 0 ]; then
  echo "ABI: TAMAM - $total sembol kontrol edildi, $allowed izinli istisna"
else
  echo "ABI: HATA - $bad / $total sembol uyumsuz ($allowed izinli istisna)" >&2
  exit 1
fi
