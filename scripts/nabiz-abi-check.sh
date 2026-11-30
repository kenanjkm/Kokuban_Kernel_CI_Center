#!/usr/bin/env bash
# Nabız: compare the built kernel's exported symbol CRCs with what the device's
# modules expect (vendor_dlkm + system_dlkm + vendor_boot, read from the phone).
# Any missing symbol or CRC mismatch means modules would fail to load -> refuse.
# Usage: nabiz-abi-check.sh <need.txt: "sym 0xcrc"> <vmlinux.symvers or Module.symvers>
set -euo pipefail
need="$1"; symvers="$2"
[ -s "$need" ] || { echo "ABI: need list missing: $need" >&2; exit 2; }
[ -s "$symvers" ] || { echo "ABI: symvers missing: $symvers" >&2; exit 2; }

report=$(awk '
  NR==FNR { crc[$2]=$1; next }
  NF<2 { next }
  !($1 in crc)        { printf "YOK  %s (beklenen %s)\n", $1, $2; bad++; next }
  crc[$1] != $2       { printf "CRC  %s (beklenen %s, kernel %s)\n", $1, $2, crc[$1]; bad++ }
  END { exit bad>0 }
' "$symvers" "$need") && ok=1 || ok=0

total=$(wc -l < "$need")
if [ "$ok" = 1 ]; then
  echo "ABI: TAMAM - $total sembolun hepsi var ve CRC'ler eslesiyor"
else
  echo "$report" | head -50
  echo "ABI: HATA - $(printf '%s\n' "$report" | wc -l) / $total sembol uyumsuz" >&2
  exit 1
fi
