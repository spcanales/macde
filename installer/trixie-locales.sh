#!/bin/bash
set -euo pipefail
test -f /.dockerenv
grep -qx VERSION_CODENAME=trixie /etc/os-release

# Debian slim normally drops all gettext catalogs. Keep Spanish on upgrades.
printf '%s\n' 'path-include /usr/share/locale/es/*' 'path-include /usr/share/locale/es_*/*' \
  > /etc/dpkg/dpkg.cfg.d/zz-macde-locales
if [ "${1:-}" = --prepare ]; then
  exit 0
fi

# Repair older persistent roots without reinstalling packages or running maintainer scripts.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
declare -A missing=()
while IFS= read -r match; do
  list=${match%:/*}
  path=/${match#*:/}
  if [ ! -s "$path" ]; then
    package=${list##*/}
    missing[${package%.list}]=1
  fi
done < <(grep -H -E '^/usr/share/locale/es/LC_MESSAGES/.*\.mo$' /var/lib/dpkg/info/*.list)
if (( ${#missing[@]} )); then
  chmod 755 "$work"
  chown _apt "$work"
  mapfile -t versions < <(dpkg-query -W -f='${binary:Package}=${Version}\n' "${!missing[@]}")
  apt-get download "${versions[@]}"
  for deb in ./*.deb; do
    dpkg-deb --fsys-tarfile "$deb" | tar -x -C / --wildcards './usr/share/locale/es/LC_MESSAGES/*.mo'
  done
fi
sed -Ei 's/^# ((en_US|es_ES|es_CL)\.UTF-8 UTF-8)$/\1/' /etc/locale.gen
locale-gen --keep-existing
for lang in en_US es_ES es_CL; do
  locale -a | grep -Fx "$lang.utf8"
done
for name in gnome-shell gnome-control-center-2.0 gdm nautilus gnome-terminal; do
  test -s "/usr/share/locale/es/LC_MESSAGES/$name.mo"
done
