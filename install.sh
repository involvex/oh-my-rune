#!/usr/bin/env bash
# Install Oh My Rune into the Rune plugins folder.
set -euo pipefail

SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FORCE=0
if [[ "${1:-}" == "--force" || "${1:-}" == "-f" ]]; then
  FORCE=1
fi

if [[ ! -f "$SOURCE/plugin.toml" ]]; then
  echo "plugin.toml not found in $SOURCE" >&2
  exit 1
fi

case "$(uname -s)" in
  Darwin)
    DEST_ROOT="${HOME}/Library/Application Support/rune-opencode/plugins"
    ;;
  *)
    DEST_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/rune-opencode/plugins"
    ;;
esac

DEST="$DEST_ROOT/oh-my-rune"
mkdir -p "$DEST_ROOT"

if [[ -e "$DEST" && "$FORCE" -ne 1 ]]; then
  read -r -p "Already installed at $DEST. Overwrite? [y/N] " answer
  case "$answer" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "Cancelled."; exit 0 ;;
  esac
fi

rm -rf "$DEST"
mkdir -p "$DEST"

for name in \
  plugin.toml \
  init.js \
  panel.js \
  context.js \
  jobs.js \
  stats.js \
  themes.js \
  rpc.js \
  format.js \
  locales \
  README.md \
  LICENSE \
  AGENTS.md
do
  if [[ -e "$SOURCE/$name" ]]; then
    cp -R "$SOURCE/$name" "$DEST/$name"
  fi
done

cat <<EOF

Installed Oh My Rune to:
  $DEST

Next:
  1. Keep @involvex/oh-my-gui enabled on your OpenCode server.
  2. Restart OpenCode (Rune) and trust the plugin when asked.
  3. Panel: /omg or Mod+Shift+G
  4. Themes: Settings > Appearance > oh-my-rune: …

EOF
