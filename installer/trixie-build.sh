#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=macde-trixie-amd64
media=macde-media-13
out="$PWD/build/images/live"
mkdir -p "$out"
if [ "$(df -Pk "$out" | awk 'END {print $4}')" -le 3200000 ]; then
  echo "Espacio insuficiente para exportar la ISO; se requieren al menos 3,200,000 KiB disponibles." >&2
  exit 1
fi
bash installer/trixie-boot.sh
editor=build/suprime-0.2.3.tar.gz
if [[ ! -s "$editor" && -z ${1:-} ]]; then
  curl -fLSs --retry 3 https://github.com/spcanales/suprime-text/releases/download/v0.2.3/Suprime-Text-0.2.3-linux-x64.tar.gz -o "$editor.partial"
  mv "$editor.partial" "$editor"
fi
if ! docker container inspect "$root" >/dev/null 2>&1; then
  docker create --platform linux/amd64 --name "$root" -v "$PWD:/project:ro" debian:trixie-slim sleep infinity
fi
if ! docker container inspect "$media" >/dev/null 2>&1; then
  docker create --name "$media" --tmpfs /stage:size=2100m -v "$PWD:/project:ro" -v "$out:/out" debian:bookworm sleep infinity
fi
docker start "$root" "$media" >/dev/null
docker exec "$media" bash -ec 'if ! command -v sqfstar; then apt-get update && apt-get install -y --no-install-recommends squashfs-tools xorriso; fi'
provision=(docker exec "$root" bash /project/installer/trixie-root.sh)
case "${1:-}" in
  --pack) ;;
  --desktop) "${provision[@]}" desktop ;;
  --offline) "${provision[@]}" configure ;;
  "") "${provision[@]}" packages
      "${provision[@]}" configure
      "${provision[@]}" media ;;
  *) exit 2 ;;
esac
docker exec "$root" dpkg-query -W -f='${Version}' macde-defaults | grep -Fx 0.11.0
docker exec "$root" bash /project/installer/check-offline.sh
test "$(df -Pk "$out" | awk 'END {print $4}')" -gt 3200000
docker exec "$media" mkdir -p /stage/live
docker exec "$root" tar -C /tmp/media -cf - dists pool | docker exec -i "$media" tar -C /stage -xf -
docker exec "$root" bash -c 'cd /boot && tar -cf - vmlinuz-* initrd.img-*' | docker exec -i "$media" tar -C /stage/live -xf -
docker exec "$root" dpkg-query -W -f='${db:Status-Abbrev}\t${Package}\t${Version}\n' |
  awk -F '\t' '$1 ~ /^ii/ {print $2 "\t" $3}' |
  docker exec -i "$media" bash -c 'cat > /stage/live/filesystem.packages'
"${provision[@]}" stream | docker exec -i "$media" sqfstar -mem 192M -processors 2 -no-progress -comp zstd /stage/live/filesystem.squashfs
docker exec "$media" bash /project/installer/trixie-media.sh
ISO="$out/macde-0.11-amd64.iso" python3 installer/qa.py verify
docker stop "$media" >/dev/null
