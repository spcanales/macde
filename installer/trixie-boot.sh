#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../build/images/live"
boot=macde-boot-amd64.iso
source_iso=macde-0.7-amd64.iso

check_boot() {
  local report
  report=$(xorriso -indev "$1" -report_el_torito plain 2>&1) || {
    echo "$report" >&2
    return 1
  }
  grep -Eq 'boot img .* BIOS +y' <<< "$report"
  grep -Eq 'boot img .* UEFI +y' <<< "$report"
  grep -Eq 'Boot record .*MBR isohybrid.*GPT.*APM' <<< "$report"
}

if [ -s "$boot" ]; then
  check_boot "$boot"
  exit 0
fi
if [ ! -s "$source_iso" ]; then
  echo "Falta $boot. Coloca una ISO $source_iso validada en $PWD para crear la plantilla." >&2
  exit 1
fi
check_boot "$source_iso"
tmp=$(mktemp -d .boot.XXXXXX)
trap 'rm -f "$tmp/boot.iso"; rmdir "$tmp"' EXIT
xorriso -indev "$source_iso" -outdev "$tmp/boot.iso" -boot_image any replay \
  -rm_r /live /.disk /pool /dists --
check_boot "$tmp/boot.iso"
mv "$tmp/boot.iso" "$boot"
