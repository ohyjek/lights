#!/usr/bin/env bash
#
# install.sh — symlink the `lights` theme-switcher into your home directory.
#
# Everything under home/ is a mirror of $HOME. This script symlinks each file
# into place (so edits in either location stay in sync through git), then
# enables the systemd user timer that drives the day/night switching.
#
# The layout follows GNU Stow's convention, so `stow --dir . --target "$HOME"
# home` does the same linking if you'd rather use stow.
#
# Idempotent — safe to re-run. Flags:
#   --uninstall   remove the symlinks and disable the timer
#   --no-apply    don't switch the appearance immediately after linking
#   -h, --help    show this help

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO_DIR/home"

apply=1
uninstall=0
while [ $# -gt 0 ]; do
  case "$1" in
    --uninstall) uninstall=1 ;;
    --no-apply)  apply=0 ;;
    -h|--help)
      printf 'usage: %s [--uninstall] [--no-apply]\n' "$0"
      exit 0 ;;
    *) printf 'install.sh: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
  shift
done

link_one() {
  local src="$1" target="$2"
  mkdir -p "$(dirname "$target")"

  if [ -L "$target" ]; then
    # Already a symlink. Leave it if it already points at our source.
    [ "$(readlink "$target")" = "$src" ] || ln -sfn "$src" "$target"
  elif [ -e "$target" ]; then
    # A real file is in the way. Replace it, but preserve anything whose
    # contents differ from what we're installing as a .pre-lights.bak.
    if cmp -s "$target" "$src"; then
      rm -f "$target"
    else
      mv "$target" "$target.pre-lights.bak"
      printf 'install.sh: backed up %s -> %s.pre-lights.bak\n' "$target" "$target"
    fi
    ln -s "$src" "$target"
  else
    ln -s "$src" "$target"
  fi
}

unlink_one() {
  local src="$1" target="$2"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
    rm -f "$target"
    printf 'install.sh: removed %s\n' "$target"
  fi
}

# Walk every regular file under home/ and act on its $HOME counterpart.
while IFS= read -r src; do
  rel="${src#"$SRC"/}"
  target="$HOME/$rel"
  if [ "$uninstall" -eq 1 ]; then
    unlink_one "$src" "$target"
  else
    link_one "$src" "$target"
  fi
done < <(find "$SRC" -type f)

# systemd user units: reload, then (un)install the timer. Guarded so the script
# still runs on machines without a systemd user session.
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload
  if [ "$uninstall" -eq 1 ]; then
    systemctl --user disable --now theme-switch.timer || true
    printf 'install.sh: disabled theme-switch.timer\n'
  else
    systemctl --user enable --now theme-switch.timer
    printf 'install.sh: enabled theme-switch.timer\n'
  fi
fi

if [ "$uninstall" -eq 1 ]; then
  printf 'install.sh: uninstalled. Backups (if any) keep the .pre-lights.bak suffix.\n'
  exit 0
fi

# Generate active.toml and apply the current sun-driven mode so the desktop is
# correct immediately rather than at the next timer tick.
if [ "$apply" -eq 1 ] && command -v gsettings >/dev/null 2>&1; then
  "$HOME/.local/bin/theme-switch" auto || true
fi

printf 'install.sh: done. Try `lights-auto`, `theme-switch status`, or `theme-switch pause`.\n'
