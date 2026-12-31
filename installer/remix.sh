#!/bin/bash
set -euo pipefail
cd /data
test -f ready
exec 9>remix.lock
flock -n 9
case "$1" in
  update)
    test "$(chroot root dpkg --print-architecture)" = amd64
    overlay=/work/live/config/includes.chroot
    for file in etc/calamares/settings.conf etc/apt/preferences.d/macde-wl \
        usr/local/sbin/macde-check usr/lib/calamares/modules/macde{pre,post}/{main.py,module.desc}; do
      install -D -m644 "$overlay/$file" "root/$file"
    done
    dpkg-deb --root-owner-group --build /work/pkg/macde-defaults root/tmp/macde.deb
    cp -n root/etc/resolv.conf resolv.orig
    trap 'cp resolv.orig root/etc/resolv.conf; rm -f root/tmp/macde.deb root/tmp/macde.list' EXIT
    cp /etc/resolv.conf root/etc/resolv.conf
    printf '%s\n' 'deb http://deb.debian.org/debian bookworm main contrib non-free non-free-firmware' > root/tmp/macde.list
    apt=(chroot root apt-get -o Dir::Etc::sourcelist=/tmp/macde.list -o Dir::Etc::sourceparts=-)
    export DEBIAN_FRONTEND=noninteractive
    if ! test -f packages-ok; then
      "${apt[@]}" update --error-on=any
      "${apt[@]}" install -y --no-remove --no-install-recommends smartmontools gsmartcontrol isenkram-cli
      "${apt[@]}" clean
      touch packages-ok
    fi
    chroot root dpkg --force-confnew -i /tmp/macde.deb
    chroot root modinfo -k 6.1.0-44-amd64 -n wl
    chroot root dpkg-query -W -f='${db:Status-Abbrev}\t${Package}\t${Version}\n' | awk -F '\t' '$1 ~ /^ii/ {print $2 "\t" $3}' > filesystem.packages
    grep -Fx $'macde-defaults\t0.4.0' filesystem.packages
    ;;
  pack)
    test ! -e root/tmp/macde-test
    test -s filesystem.packages
    dest=/output/images/live
    mkdir -p "$dest"
    mksquashfs root filesystem.squashfs -noappend -comp zstd -Xcompression-level 5 -no-progress -mem 512M -wildcards -e 'var/lib/apt/lists/*' 'var/cache/app-info/*' 'var/cache/swcatalog/*'
    xorriso -osirrox on -indev /input.iso -extract /sha256sum.txt original.sha -extract /boot/grub/grub.cfg grub.orig
    mkdir -p boot/grub
    awk '/^menuentry "Live system \(amd64\)"/ {print "set default=0\nset timeout=5"} {print}' grub.orig > boot/grub/grub.cfg
    grep -q '^set timeout=5' boot/grub/grub.cfg
    grep -Ev '  ./live/filesystem\.|  ./boot/grub/grub.cfg$' original.sha > sha256sum.txt
    sha256sum ./boot/grub/grub.cfg >> sha256sum.txt
    sha256sum filesystem.packages filesystem.squashfs | sed 's|  filesystem|  ./live/filesystem|' >> sha256sum.txt
    tmp="$dest/macde-0.4-amd64.iso.partial"
    test ! -e "$tmp"
    xorriso -indev /input.iso -outdev "$tmp" -boot_image any replay \
      -map boot/grub/grub.cfg /boot/grub/grub.cfg -map filesystem.squashfs /live/filesystem.squashfs \
      -map filesystem.packages /live/filesystem.packages -map sha256sum.txt /sha256sum.txt
    mv "$tmp" "$dest/macde-0.4-amd64.iso"
    rm -f filesystem.squashfs
    ;;
  *) exit 2 ;;
esac
