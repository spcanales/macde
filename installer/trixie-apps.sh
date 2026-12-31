#!/bin/bash
# Sourced by the host downloader and the Debian 13 packager, from the project root.
puerto=build/puerto_0.13.0_amd64.deb
musica=build/musica_1.5.2_amd64.deb
editor=build/suprime-0.2.4.tar.gz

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
    check_asset "$puerto" 187f8f774de943920b808beca3fc7db0e370fc76a3dc57e4dea51dab926c54fc \
        Puerto/releases/download/v0.13.0/puerto_0.13.0_amd64.deb "${1:-offline}"
    check_asset "$musica" 21ee88a0971f82aa0b2a7790416aaeb2b895db1f688ad828d4d7481eb13f5fed \
        Musica/releases/download/v1.5.2/Musica-linux-amd64.deb "${1:-offline}"
    check_asset "$editor" ccbb0362d06699510ac6eef7a0799cc4ef3e39d905f319256af6dce3e0c04216 \
        suprime-text/releases/download/v0.2.4/Suprime-Text-0.2.4-linux-x64.tar.gz "${1:-offline}"
}
