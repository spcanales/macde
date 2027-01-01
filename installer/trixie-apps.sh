#!/bin/bash
# Sourced by the host downloader and the Debian 13 packager, from the project root.
puerto_version=0.14.0
musica_version=1.5.4
suprime_version=0.2.4
puerto="build/puerto_${puerto_version}_amd64.deb"
musica="build/musica_${musica_version}_amd64.deb"
editor="build/suprime-$suprime_version.tar.gz"

check_asset() {
    local path=$1 sha=$2 url=$3 mode=$4
    local hash=(sha256sum)
    if ! command -v sha256sum >/dev/null; then
        hash=(shasum -a 256)
    fi
    if [[ ! -s "$path" && $mode == fetch ]]; then
        curl -fsSL --retry 3 "https://github.com/spcanales/$url" -o "$path.partial"
        printf '%s  %s\n' "$sha" "$path.partial" | "${hash[@]}" -c - || return 1
        mv "$path.partial" "$path"
    else
        printf '%s  %s\n' "$sha" "$path" | "${hash[@]}" -c -
    fi
}

check_apps() {
    check_asset "$puerto" 925bf7d89d8ec532586e8f05350d536fc584775ddab6eb0c14c84a9b8f5e4295 \
        "Puerto/releases/download/v$puerto_version/${puerto##*/}" "${1:-offline}"
    check_asset "$musica" 4ec31c63effeba04d69481492c5bd0d007f24fbdeba486fb2d2f68f6ae64fb18 \
        "Musica/releases/download/v$musica_version/Musica-linux-amd64.deb" "${1:-offline}"
    check_asset "$editor" ccbb0362d06699510ac6eef7a0799cc4ef3e39d905f319256af6dce3e0c04216 \
        "suprime-text/releases/download/v$suprime_version/Suprime-Text-$suprime_version-linux-x64.tar.gz" "${1:-offline}"
}
