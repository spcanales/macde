#!/bin/bash
set -euo pipefail
test -f /.dockerenv
test "$(dpkg --print-architecture)" = amd64
grep -qx VERSION_CODENAME=trixie /etc/os-release
cd /project
export DEBIAN_FRONTEND=noninteractive
source installer/trixie-apps.sh
check_installed_apps() {
    local app favorites
    dpkg-query -W -f='${Version}' puerto | grep -Fx "$puerto_version"
    dpkg-query -W -f='${Version}' musica | grep -Fx "$musica_version"
    suprime-text --version | grep -Fx "Suprime Text $suprime_version"
    favorites=$(gsettings get org.gnome.shell favorite-apps)
    for app in Puerto local.musica.player suprime-text; do
        desktop-file-validate "/usr/share/applications/$app.desktop"
        grep -Fq "'$app.desktop'" <<< "$favorites"
    done
    for app in puerto musica ssh sftp secret-tool ffmpeg node; do
        command -v "$app" >/dev/null
    done
}
install_defaults() {
    local pkg
    pkg=$(mktemp -d)
    cp -R pkg/macde-defaults/. "$pkg"
    bash installer/trixie-brand.sh "$pkg"
    dpkg-deb --root-owner-group --build "$pkg" /tmp/macde-defaults.deb
    rm -rf "$pkg"
    dpkg --force-confnew -i /tmp/macde-defaults.deb
    dconf update
    dconf compile /tmp/macde-gdm /usr/share/gdm/dconf
    gsettings get org.gnome.shell enabled-extensions | grep -F panel@macde.local
    gsettings get org.gnome.shell.extensions.dash-to-dock running-indicator-style | grep -Fx "'DOT'"
    check_installed_apps
}
case "${1:-}" in
  check-apps)
    check_apps
    check_installed_apps
    ;;
  desktop)
    install -m644 live/config/includes.chroot/usr/share/applications/install-debian.desktop /usr/share/applications/
    sh live/config/hooks/live/030-calamares.hook.chroot
    test "$(plymouth-set-default-theme)" = macde
    grep -Fx usr/share/plymouth/themes/macde/watermark.png /tmp/initrd-files
    install_defaults
    ;;
  packages)
    check_apps
    bash installer/trixie-locales.sh --prepare
    sed -i 's/^Components: main$/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
    apt-get update --error-on=any
    mapfile -t packages < installer/profiles/trixie.packages
    apt-get install -y --no-install-recommends "${packages[@]}" "./$puerto" "./$musica"
    bash installer/trixie-locales.sh
    apt-get clean
    ;;
  configure)
    update-cracklib
    cp -R --no-preserve=ownership live/config/includes.chroot/. /
    sed -i -e 's/Debian 12 Bookworm/Debian 13 Trixie/g' -e 's/GNOME 12/GNOME 13/' -e '/shortVersion:/s/12/13/' /etc/calamares/branding/macde/branding.desc
    sed -i 's/Debian 12 with/Debian 13 with/' /etc/calamares/branding/macde/show.qml
    sed -i 's/ main non-free-firmware/ main contrib non-free non-free-firmware/g' /usr/share/calamares/helpers/calamares-sources-final
    chown -R root:root /etc/calamares /usr/lib/calamares/modules/macde{pre,post}
    sh live/config/hooks/live/030-calamares.hook.chroot
    sh live/config/hooks/live/040-offline-packages.hook.chroot
    install_defaults
    plymouth-set-default-theme macde
    printf 'plymouth_theme: macde\n' > /etc/calamares/modules/plymouthcfg.conf
    test -x /usr/bin/gnome-firmware
    test -x /usr/bin/gnome-software
    locale-gen --keep-existing
    systemctl set-default graphical.target
    systemctl enable NetworkManager
    test -f /usr/lib/systemd/system/gdm.service
    ln -sfn /usr/lib/systemd/system/gdm.service /etc/systemd/system/display-manager.service
    test -f /etc/systemd/system/basic.target.wants/live-config.service
    test -x /usr/bin/calamares-install-debian
    test -x /usr/lib/systemd/user-environment-generators/80-macde-qemu
    test -f /etc/skel/.config/gnome-initial-setup-done
    kernel=$(basename "$(readlink -f /vmlinuz)" | sed 's/^vmlinuz-//')
    for driver in wl applesmc coretemp hid_apple bcm5974 i915 nouveau snd_hda_intel; do
      modinfo -k "$kernel" -n "$driver"
    done
    systemctl is-enabled mbpfan
    test -x /usr/local/bin/macde-hardware
    update-initramfs -u -k "$kernel"
    lsinitramfs "/boot/initrd.img-$kernel" > /tmp/initrd-files
    grep -x scripts/live /tmp/initrd-files
    grep -Fx usr/share/plymouth/themes/macde/watermark.png /tmp/initrd-files
    ;;
  media)
    mkdir -p /tmp/media/{pool/main,dists/trixie/main/binary-amd64}
    cd /tmp/media/pool/main
    apt-get download grub-efi grub-efi-amd64 grub-pc
    cd /tmp/media
    dpkg-scanpackages pool /dev/null > dists/trixie/main/binary-amd64/Packages
    gzip -kc dists/trixie/main/binary-amd64/Packages > dists/trixie/main/binary-amd64/Packages.gz
    ;;
  stream)
    check_installed_apps >&2
    for lang in en_US es_ES es_CL; do
      locale -a | grep -Fx "$lang.utf8" >&2
    done
    test -s /usr/share/locale/es/LC_MESSAGES/gnome-shell.mo
    cd /
    for tool in mkfs.ext4 mkfs.fat unsquashfs sgdisk grub-install efibootmgr; do
      command -v "$tool" >&2
    done
    test -z "$(dpkg --audit)"
    for suffix in hwm pwd pwi; do
      test -s "/var/cache/cracklib/cracklib_dict.$suffix"
    done
    test -x /usr/local/bin/macde-control
    test -f /tmp/initrd-files
    staging=$(mktemp -d)
    trap 'rm -rf "$staging"' EXIT
    mkdir -p "$staging"/{etc/apt/sources.list.d,tmp,dev,proc,sys,run}
    chmod 1777 "$staging/tmp"
    touch "$staging"/etc/{machine-id,resolv.conf}
    printf '127.0.0.1 localhost\n127.0.1.1 macde-live\n::1 localhost\n' > "$staging/etc/hosts"
    printf 'macde-live\n' > "$staging/etc/hostname"
    printf 'deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware\n' > "$staging/etc/apt/sources.list.d/base.list"
    tar --numeric-owner --xattrs --xattrs-include='security.capability' --one-file-system \
      --exclude='./.dockerenv' --exclude='./core' --exclude='./core.*' \
      --exclude='./project' --exclude='./tmp' --exclude='./proc' \
      --exclude='./sys' --exclude='./dev' --exclude='./run' --exclude='./root/.*history' \
      --exclude='./etc/hosts' --exclude='./etc/hostname' --exclude='./etc/resolv.conf' \
      --exclude='./etc/xdg/autostart/calamares-desktop-icon.desktop' \
      --exclude='./etc/machine-id' --exclude='./etc/apt/sources.list.d/debian.sources' \
      --exclude='./etc/apt/apt.conf.d/docker-*' --exclude='./etc/dpkg/dpkg.cfg.d/docker' \
      --exclude='./usr/sbin/policy-rc.d' --exclude='./etc/apt/apt.conf.d/01autoremove-kernels' \
      --exclude='./var/lib/dbus/machine-id' --exclude='./var/lib/dkms/mok.*' \
      --exclude='./etc/ssh/ssh_host_*' --exclude='./etc/ssl/private/*' \
      --exclude='./var/log/*' --exclude='./var/cache/apt/*' --exclude='./var/lib/apt/lists/*' \
      --exclude='./calamares-settings-debian*.deb' --exclude='./var/lib/systemd/random-seed' \
      -cf - . -C "$staging" etc/machine-id etc/resolv.conf etc/hostname etc/hosts \
      etc/apt/sources.list.d/base.list tmp dev proc sys run
    ;;
  *) exit 2 ;;
esac
