#!/usr/bin/env bash
# Install the tess-briefer add-on into tess's native custom-commands layer
# (~/.config/tess/commands), which SURVIVES tess updates. Idempotent.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
CFG="$HOME/.config/tess"
CMDS="$CFG/commands"
mkdir -p "$CMDS"

echo "==> tess-briefer add-on install"

# 0) sanity: tess installed + supports the custom-commands layer
if [ ! -e "$BIN/tess" ]; then
  echo "   ERROR: tess not found at $BIN/tess — install tess first (its install.sh)."; exit 1
fi
if ! grep -q 'config/tess/commands' "$BIN/tess" 2>/dev/null; then
  echo "   WARN: this tess predates the custom-commands layer. Run 'tess update' first,"
  echo "         then re-run this installer."
fi

# 1) install the two commands into the update-proof layer (+ short alias mb)
chmod +x "$HERE/bin/_tess-email" "$HERE/bin/_tess-meeting-briefer"
ln -sf "$HERE/bin/_tess-email"           "$CMDS/email"
ln -sf "$HERE/bin/_tess-meeting-briefer" "$CMDS/meeting-briefer"
ln -sf "$HERE/bin/_tess-meeting-briefer" "$CMDS/mb"
echo "   installed: tess email · tess meeting-briefer · tess mb  (in $CMDS)"

# migrate: remove artifacts from the old plugin-fallback approach, if present
rm -f "$BIN/_tess-email" "$BIN/_tess-meeting-briefer" "$BIN/_tess-mail" "$BIN/_tess-mb" 2>/dev/null || true

# 2) scaffold add-on config (never clobber)
if [ ! -f "$CFG/briefer.config" ]; then
  cp "$HERE/config.example" "$CFG/briefer.config"
  echo "   wrote $CFG/briefer.config"
else
  echo "   $CFG/briefer.config exists (left as-is)"
fi
# shellcheck disable=SC1090
. "$CFG/briefer.config" 2>/dev/null || true
: "${TESS_QUICKMAIL_DIR:=$HOME/Developer/quickmail}"
: "${TESS_BRIEFER_DIR:=$HOME/Developer/Demos/meeting-briefer}"

# 3) ensure node deps for the wrapped tools
for d in "$TESS_QUICKMAIL_DIR" "$TESS_BRIEFER_DIR"; do
  if [ -f "$d/package.json" ] && [ ! -d "$d/node_modules" ]; then
    echo "   npm install in $d …"
    ( cd "$d" && npm install --silent ) || echo "     (npm install failed — run it manually)"
  fi
done

cat <<EOF

==> done. These now show under 'tess' → 🧩 YOUR COMMANDS and survive tess updates.
     tess email -h
     tess email you@x.com "hi" "body" --preview
     tess meeting-briefer status
     tess meeting-briefer doctor

   First-time meeting-briefer setup:
     tess meeting-briefer oauth   →   verify   →   install
EOF
