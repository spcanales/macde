#!/bin/bash
set -euo pipefail
media=${1:-/tmp/media}
test -s "$media/dists/trixie/main/binary-amd64/Packages.gz"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work"/{lists/partial,sources,archives/partial}
chmod 711 "$work"
printf 'deb [trusted=yes] file:%s trixie main\n' "$media" > "$work/local.list"
apt=(apt-get -o Dir::Etc::sourcelist="$work/local.list" -o Dir::Etc::sourceparts="$work/sources"
    -o Dir::State::lists="$work/lists" -o Dir::Cache::archives="$work/archives"
    -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache= -o Acquire::Languages=none
    -o Acquire::CompressionTypes::Order::=gz)
"${apt[@]}" update -qq --error-on=any
for loader in grub-efi grub-pc; do
    "${apt[@]}" -s --no-remove install "$loader" > "$work/plan"
    grep "^Inst $loader " "$work/plan"
done
mapfile -t names < <(awk -F"'" '/^      - / {print $2}' /etc/calamares/modules/packages.conf)
test "${#names[@]}" -gt 0
"${apt[@]}" -s --purge -q -y remove "${names[@]}" > "$work/plan"
diff -u <(printf '%s\n' "${names[@]}" | sort) <(awk '/^Purg / {print $2}' "$work/plan" | sort)
echo "Offline: EFI, BIOS y retirada de ${#names[@]} paquetes verificados en simulacion"
