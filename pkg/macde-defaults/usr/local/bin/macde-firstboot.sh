#!/bin/sh
set -eu

INSTALLER_DESKTOP_SOURCE="/usr/share/applications/install-debian.desktop"
INSTALLER_DESKTOP_NAME="Install MacDE.desktop"

resolve_desktop_dir() {
  desktop_dir=""
  if command -v xdg-user-dir >/dev/null 2>&1; then
    desktop_dir="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
  fi

  case "$desktop_dir" in
    ""|"$HOME")
      if [ -d "$HOME/Desktop" ] || [ ! -e "$HOME/Desktop" ]; then
        desktop_dir="$HOME/Desktop"
      else
        desktop_dir="$HOME/Escritorio"
      fi
      ;;
  esac

  printf '%s\n' "$desktop_dir"
}

mark_trusted_desktop_file() {
  desktop_file="$1"
  [ -f "$desktop_file" ] || return 0
  chmod +x "$desktop_file" || true
  if command -v gio >/dev/null 2>&1; then
    gio set "$desktop_file" metadata::trusted true >/dev/null 2>&1 || true
  fi
}

remove_duplicate_installer_shortcuts() {
  desktop_dir="$1"
  canonical="$desktop_dir/$INSTALLER_DESKTOP_NAME"
  [ -d "$desktop_dir" ] || return 0

  for candidate in "$desktop_dir"/*.desktop; do
    [ -e "$candidate" ] || continue
    [ "$candidate" = "$canonical" ] && continue
    if grep -Eq '^Exec=(calamares-)?install-debian($| )' "$candidate" >/dev/null 2>&1; then
      rm -f "$candidate"
    fi
  done
}

ensure_installer_shortcut() {
  [ -d /run/live/medium ] || return 0
  command -v calamares >/dev/null 2>&1 || return 0
  [ -f "$INSTALLER_DESKTOP_SOURCE" ] || return 0
  desktop_dir="$(resolve_desktop_dir)"
  mkdir -p "$desktop_dir"
  cp -f "$INSTALLER_DESKTOP_SOURCE" "$desktop_dir/$INSTALLER_DESKTOP_NAME"
  mark_trusted_desktop_file "$desktop_dir/$INSTALLER_DESKTOP_NAME"
  remove_duplicate_installer_shortcuts "$desktop_dir"
}

# Keep the selected layout first; never replace a custom variant or user changes.
state="${XDG_STATE_HOME:-$HOME/.local/state}/macde"
if [ ! -e "$state/keyboard.done" ] && [ -r /etc/default/keyboard ]; then
  mkdir -p "$state"
  layout=$(sed -n 's/^XKBLAYOUT=//p' /etc/default/keyboard | tr -d '"')
  variant=$(sed -n 's/^XKBVARIANT=//p' /etc/default/keyboard | tr -d '"')
  sources=$(gsettings get org.gnome.desktop.input-sources sources || true)
  case "$layout" in
    us) extras="('xkb', 'es'), ('xkb', 'latam')" ;;
    es) extras="('xkb', 'us'), ('xkb', 'latam')" ;;
    latam) extras="('xkb', 'us'), ('xkb', 'es')" ;;
    *) extras="" ;;
  esac
  if [ -n "$extras" ] && [ -z "$variant" ]; then
    case "$sources" in
      "@a(ss) []"|"[]"|"[('xkb', '$layout')]")
        gsettings set org.gnome.desktop.input-sources sources "[('xkb', '$layout'), $extras]" || true ;;
    esac
  fi
  touch "$state/keyboard.done"
fi

# dconf supplies defaults without rewriting the user's settings at login.
if [ -d /run/live/medium ] || [ -d /run/live/rootfs ]; then
  ensure_installer_shortcut
  if [ -x /usr/local/bin/macde-repair ]; then
    recovery="$(resolve_desktop_dir)/MacDE-Recovery.desktop"
    mkdir -p "$HOME/.local/share/applications"
    cp /usr/share/macde/recovery.desktop "$HOME/.local/share/applications/macde-recovery.desktop"
    cp /usr/share/macde/recovery.desktop "$recovery"
    mark_trusted_desktop_file "$recovery"
  fi
elif [ ! -f "${XDG_STATE_HOME:-$HOME/.local/state}/macde/welcome.done" ]; then
  exec /usr/local/bin/macde-control --welcome
fi
