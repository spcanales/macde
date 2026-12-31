#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
LIVE_TEMPLATE_DIR="$ROOT_DIR/live"
LIVE_WORK_DIR="$BUILD_DIR/live-work"
LIVE_CONFIG_PACKAGES_DIR="$LIVE_WORK_DIR/config/packages.chroot"
LIVE_VENDOR_DIR="$LIVE_WORK_DIR/config/includes.chroot/usr/share/macde/vendor"
PKG_DIR="$ROOT_DIR/pkg/macde-defaults"
OUTPUT_DEB="$BUILD_DIR/macde-defaults_all.deb"
IMAGE_OUTPUT_DIR="$BUILD_DIR/images/live"

MACDE_ARCH="${MACDE_ARCH:-amd64}"
MACDE_DIST="${MACDE_DIST:-bookworm}"
MACDE_SKIP_LB_BUILD="${MACDE_SKIP_LB_BUILD:-0}"
MACDE_PY3COMPILE_WORKAROUND="${MACDE_PY3COMPILE_WORKAROUND:-1}"
IMAGE_NAME="${IMAGE_NAME:-macde-live-$MACDE_ARCH}"
THEME_CACHE_DIR="${MACDE_THEME_CACHE_DIR:-$BUILD_DIR/theme-cache}"
LB_CACHE_DIR="${MACDE_LB_CACHE_DIR:-}"

WHITE_SUR_GTK_URL="${WHITE_SUR_GTK_URL:-https://github.com/vinceliuice/WhiteSur-gtk-theme/archive/7ce45b4593cc5dc0073536e48761235c4acfe477.tar.gz}"
WHITE_SUR_ICONS_URL="${WHITE_SUR_ICONS_URL:-https://github.com/vinceliuice/WhiteSur-icon-theme/archive/bab5833b5cae200bccb786a2d3d6afa2201e7806.tar.gz}"
WHITE_SUR_CURSORS_URL="${WHITE_SUR_CURSORS_URL:-https://github.com/vinceliuice/WhiteSur-cursors/archive/e190baf618ed95ee217d2fd45589bd309b37672b.tar.gz}"

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Falta el comando requerido: $1" >&2
    exit 1
  fi
}

download_theme() {
  local url="$1"
  local output="$2"
  local cache_name
  cache_name="$(printf %s "$url" | sha256sum | cut -d' ' -f1)-$(basename "$output")"
  local cache_file="$THEME_CACHE_DIR/$cache_name"

  mkdir -p "$THEME_CACHE_DIR"
  if [ -s "$cache_file" ]; then
    echo "==> Reutilizando $cache_name"
  else
    echo "==> Descargando $cache_name"
    curl -fsSL "$url" -o "$cache_file.part"
    mv "$cache_file.part" "$cache_file"
  fi

  cp "$cache_file" "$output"
}

apply_py3compile_workaround() {
  if [ "$MACDE_PY3COMPILE_WORKAROUND" != "1" ]; then
    return 0
  fi

  if [ ! -d chroot ]; then
    return 0
  fi

  echo "==> Aplicando workaround py3compile en chroot (emulacion qemu)"
  chroot chroot /bin/sh -eu -c '
dpkg-divert --local --rename --add --divert /usr/bin/py3compile.real /usr/bin/py3compile >/dev/null 2>&1 || true
cat > /usr/bin/py3compile <<'"'"'EOF'"'"'
#!/bin/sh
exit 0
EOF
chmod +x /usr/bin/py3compile
'
}

require_cmd curl
require_cmd dpkg-deb
require_cmd lb

BASE="$BUILD_DIR/live-base"
MODE="${MACDE_MODE:-iso}"
mkdir -p "$BUILD_DIR" "$IMAGE_OUTPUT_DIR"
cd "$ROOT_DIR"
hash_tree() {
  find "$@" -type f -print0 | sort -z | xargs -0 sha256sum
  find "$@" -printf '%m %p %l\n' | sort
}
key="$({
  printf '%s\n' "$MACDE_ARCH" "$MACDE_DIST" "$IMAGE_NAME" "$MACDE_PY3COMPILE_WORKAROUND" \
    "$WHITE_SUR_GTK_URL" "$WHITE_SUR_ICONS_URL" "$WHITE_SUR_CURSORS_URL"
  hash_tree live installer/build-live.sh installer/docker pkg/macde-defaults/DEBIAN
} | sha256sum)"
defaults="$(hash_tree pkg/macde-defaults | sha256sum)"
dpkg-deb --build "$PKG_DIR" "$OUTPUT_DEB"

if findmnt -rn -o TARGET | awk -v p="$LIVE_WORK_DIR/" 'index($0,p)==1 {found=1} END {exit !found}'; then
  echo "Hay montajes activos bajo $LIVE_WORK_DIR" >&2
  exit 1
fi
rm -rf "$LIVE_WORK_DIR"

prepare_base() {
  mkdir -p "$LIVE_CONFIG_PACKAGES_DIR" "$LIVE_VENDOR_DIR"

  if [ -n "$LB_CACHE_DIR" ] && [ -d "$LB_CACHE_DIR" ]; then
    echo "==> Restaurando cache live-build"
    mkdir -p "$LIVE_WORK_DIR/cache"
    rsync -a --delete --no-devices --no-specials --exclude 'bootstrap/' "$LB_CACHE_DIR"/ "$LIVE_WORK_DIR/cache"/
  fi

  echo "==> Preparando arbol live-build"
  cp -R "$LIVE_TEMPLATE_DIR"/. "$LIVE_WORK_DIR"/
  cp "$OUTPUT_DEB" "$LIVE_CONFIG_PACKAGES_DIR"/

  download_theme "$WHITE_SUR_GTK_URL" "$LIVE_VENDOR_DIR/whitesur-gtk.tar.gz"
  download_theme "$WHITE_SUR_ICONS_URL" "$LIVE_VENDOR_DIR/whitesur-icons.tar.gz"
  download_theme "$WHITE_SUR_CURSORS_URL" "$LIVE_VENDOR_DIR/whitesur-cursors.tar.gz"

  cd "$LIVE_WORK_DIR"

  echo "==> Configurando live-build"
  lb config \
    --apt apt-get \
    --architecture "$MACDE_ARCH" \
    --distribution "$MACDE_DIST" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --cache true \
    --cache-packages true \
    --binary-images iso-hybrid \
    --bootloaders "syslinux,grub-efi" \
    --firmware-chroot false \
    --firmware-binary false \
    --debian-installer none \
    --apt-recommends true \
    --image-name "$IMAGE_NAME" \
    --updates true \
    --bootappend-live "boot=live components live-media=removable live-media-timeout=30 username=macde hostname=macde-live user-fullname=MacDE Live locales=en_US.UTF-8 keyboard-layouts=us quiet splash"

  if [ "$MACDE_SKIP_LB_BUILD" = "1" ]; then
    echo "Configuracion live-build generada en $LIVE_WORK_DIR"
    exit 0
  fi

  echo "==> Construyendo base Debian"
  lb bootstrap
  apply_py3compile_workaround
  lb chroot
  lb installer

  if [ -n "$LB_CACHE_DIR" ] && [ -d "$LIVE_WORK_DIR/cache" ]; then
    echo "==> Guardando cache live-build"
    mkdir -p "$LB_CACHE_DIR"
    rsync -a --delete --no-devices --no-specials --exclude 'bootstrap/' "$LIVE_WORK_DIR/cache"/ "$LB_CACHE_DIR"/
  fi

  # The external cache already holds these archives.
  if [ -n "$LB_CACHE_DIR" ]; then
    rm -rf "$LIVE_WORK_DIR/cache/packages.chroot"
  fi
  printf '%s\n' "$defaults" > .defaults-hash
  printf '%s\n' "$key" > .base-hash
  cd "$ROOT_DIR"
  mv "$LIVE_WORK_DIR" "$BASE"
}

if [ "$MACDE_SKIP_LB_BUILD" = 1 ]; then
  prepare_base
elif [ "$MODE" = base ] || [ ! -f "$BASE/.base-hash" ] || [ "$(cat "$BASE/.base-hash")" != "$key" ]; then
  rm -rf "$BASE"
  prepare_base
else
  echo "==> Reutilizando base Debian"
fi
if [ "$MODE" = base ]; then exit 0; fi

# Never let lb binary mutate the reusable chroot.
cp -a --reflink=auto "$BASE" "$LIVE_WORK_DIR"
cd "$LIVE_WORK_DIR"
if [ "$(cat .defaults-hash)" != "$defaults" ]; then
  cp "$OUTPUT_DEB" chroot/tmp/macde-defaults.deb
  chroot chroot dpkg --force-confnew -i /tmp/macde-defaults.deb
  rm chroot/tmp/macde-defaults.deb
  cp "$OUTPUT_DEB" "$LIVE_CONFIG_PACKAGES_DIR/"
fi
for kernel in chroot/boot/vmlinuz-*; do
  chroot chroot modinfo -k "${kernel##*/vmlinuz-}" wl >/dev/null
done
lb binary
iso="$IMAGE_NAME-$MACDE_ARCH.hybrid.iso"
test -s "$iso"
mv "$iso" "$IMAGE_OUTPUT_DIR/"
echo "ISO: $IMAGE_OUTPUT_DIR/$iso"
