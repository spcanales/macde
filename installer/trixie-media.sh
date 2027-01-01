#!/bin/bash
set -euo pipefail
cd /stage
src=/out/macde-boot-amd64.iso
version=$(awk '/^Version: / {print $2}' /project/pkg/macde-defaults/DEBIAN/control)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
dest="/out/macde-$version-amd64.iso"
if [ "${1:-}" = --test ]; then
  dest=/out/macde-repack-test.iso
  test ! -e "$dest"
fi
test -s "$src"
test ! -e "$dest.partial"
test -s live/filesystem.squashfs
test -s dists/trixie/main/binary-amd64/Packages.gz
kernel=$(basename "$(find live -name 'vmlinuz-*' -print -quit)")
test -s "live/initrd.img-${kernel#vmlinuz-}"
ln -sfn "$kernel" live/vmlinuz
ln -sfn "initrd.img-${kernel#vmlinuz-}" live/initrd.img
mkdir -p boot/grub isolinux .disk
printf '%s\n' "MacDE $version Debian 13 Trixie amd64 Live" > .disk/info
# Debian's 1190-broadcom-sta can blacklist wl after detecting a supported PCI ID.
args='boot=live components live-config.nocomponents=broadcom-sta username=macde hostname=macde-live'
printf '%s\n' 'set default=0' 'set timeout=10' > boot/grub/grub.cfg
printf '%s\n' 'default macde' 'prompt 1' 'timeout 100' \
  'say macde: English (US) | es: Espanol (ES) | latam: Espanol (Latinoamerica)' > isolinux/isolinux.cfg
entry() {
  local params="$args locales=$3.UTF-8 keyboard-layouts=$4 $5"
  printf '%s\n' "menuentry \"MacDE $version - $2\" {" "  linux /live/vmlinuz $params" \
    '  initrd /live/initrd.img' '}' >> boot/grub/grub.cfg
  printf '%s\n' "label $1" '  linux /live/vmlinuz' '  initrd /live/initrd.img' \
    "  append $params" >> isolinux/isolinux.cfg
}
entry macde 'English (US)' en_US us 'quiet splash'
entry es 'Espanol (Espana)' es_ES es 'quiet splash'
entry latam 'Espanol (Chile, teclado latinoamericano)' es_CL latam 'quiet splash'
entry diagnostics 'Diagnostics' en_US us ''
cp isolinux/isolinux.cfg isolinux/live.cfg
xorriso -osirrox on -indev "$src" -extract /sha256sum.txt /tmp/base.sha
grep -Ev '  \./(live/|dists/|pool/|\.disk/|boot/grub/grub.cfg|isolinux/(isolinux|live).cfg)' /tmp/base.sha > sha256sum.txt
find ./live ./dists ./pool ./boot ./isolinux ./.disk -type f -print0 | sort -z | xargs -0 sha256sum >> sha256sum.txt
required=$(( $(du -sk /stage | cut -f1) + 1536000 ))
test "$(df -Pk /out | awk 'END {print $4}')" -gt "$required" || {
  echo "No hay espacio para la ISO y la reserva de 1,5 GB" >&2
  exit 1
}
xorriso -indev "$src" -outdev "$dest.partial" -boot_image any replay \
  -volid "MACDE_${version/./}" -map live /live -map .disk /.disk \
  -map dists /dists -map pool /pool -map boot/grub/grub.cfg /boot/grub/grub.cfg \
  -map isolinux/isolinux.cfg /isolinux/isolinux.cfg -map isolinux/live.cfg /isolinux/live.cfg \
  -map sha256sum.txt /sha256sum.txt
mv "$dest.partial" "$dest"
