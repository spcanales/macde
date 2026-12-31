#!/bin/bash
set -euo pipefail
pkg=${1:?package staging directory required}
share="$pkg/usr/share"
archive=/project/build/suprime-0.2.3.tar.gz
echo "dcb5265acc2391b855a5d7825303783c44a14a892879cc91205d84f817929976  $archive" | sha256sum -c -
editor=$(mktemp -d)
trap 'rm -rf "$editor"' EXIT
tar -xzf "$archive" -C "$editor" --strip-components=1
install -Dm755 "$editor/suprime-text" "$pkg/usr/bin/suprime-text"
install -Dm644 "$editor/LICENSE" "$share/doc/suprime-text/copyright"
install -Dm644 "$editor/suprime-text.desktop" "$share/applications/suprime-text.desktop"
install -Dm644 "$editor/suprime-text.png" "$share/pixmaps/suprime-text.png"
images="$share/backgrounds"
theme="$share/plymouth/themes/macde"
logo=live/config/includes.chroot/etc/calamares/branding/macde/macde-logo.svg
install -Dm644 "$logo" "$share/icons/hicolor/scalable/apps/macde-control.svg"
chmod 755 "$pkg/etc/initramfs-tools/hooks/macde-watermark"
mkdir -p "$images" "$theme"
for name in mountain sunrise fjord; do
  install -m644 "$share/macde/wallpapers/$name.svg" "$images/macde-$name.svg"
done
# Keep Debian's password prompt, keyboard layout and update progress screens.
spinner=/usr/share/plymouth/themes/spinner
cp "$spinner"/*.png "$theme/"
sed -e '/^Name\[/d' -e 's/^Name=.*/Name=MacDE/' \
    -e 's|^ImageDir=.*|ImageDir=/usr/share/plymouth/themes/macde|' \
    -e 's/^BackgroundStartColor=.*/BackgroundStartColor=0x162d3a/' \
    -e 's/^BackgroundEndColor=.*/BackgroundEndColor=0x324f60/' \
    -e 's/^WatermarkVerticalAlignment=.*/WatermarkVerticalAlignment=.44/' \
    "$spinner/spinner.plymouth" > "$theme/macde.plymouth"
python3 - "$logo" "$theme/watermark.png" <<'PY'
import sys
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf
pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(sys.argv[1], 96, 96, True)
pixbuf.savev(sys.argv[2], "png", [], [])
PY
