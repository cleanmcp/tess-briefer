#!/usr/bin/env bash
# Install the tess-briefer add-on: symlink handlers, scaffold config, teach tess the
# generic add-on plugin-fallback, and ensure node deps. Idempotent — safe to re-run.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
CFG="$HOME/.config/tess"
mkdir -p "$BIN" "$CFG"

echo "==> tess-briefer add-on install"

# 1) symlink handlers (+ short aliases) into ~/.local/bin (same dir/mechanism core tess uses)
for h in _tess-email _tess-meeting-briefer; do
  chmod +x "$HERE/bin/$h"
  ln -sf "$HERE/bin/$h" "$BIN/$h"
  echo "   linked $h"
done
ln -sf "$HERE/bin/_tess-email" "$BIN/_tess-mail"          # alias -> tess mail
ln -sf "$HERE/bin/_tess-meeting-briefer" "$BIN/_tess-mb"  # alias -> tess mb
echo "   aliases: tess mail, tess mb"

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

# 3) teach tess to dispatch ANY _tess-<name> add-on (generic plugin-fallback), idempotent.
#    ~/.local/bin/tess is a symlink into the tess repo, so this edits the repo copy.
TESS_BIN="$(command -v tess || true)"; [ -n "$TESS_BIN" ] || TESS_BIN="$BIN/tess"
if [ -e "$TESS_BIN" ]; then
  if grep -q 'tess-plugin-fallback' "$TESS_BIN" 2>/dev/null; then
    echo "   tess plugin-fallback already present"
  else
    awk '/^  \*\)/ && !d {print; \
      print "    # tess-plugin-fallback: any _tess-<name> on PATH becomes `tess <name>` (add-ons)"; \
      print "    if [ -n \"$cmd\" ] && command -v \"_tess-$cmd\" >/dev/null 2>&1; then exec \"_tess-$cmd\" \"$@\"; fi"; \
      d=1; next} {print}' "$TESS_BIN" > "$TESS_BIN.tmp" && cat "$TESS_BIN.tmp" > "$TESS_BIN" && rm -f "$TESS_BIN.tmp"
    # Verify it actually landed (awk exits 0 even if the (*) arm wasn't found).
    if grep -q 'tess-plugin-fallback' "$TESS_BIN"; then
      echo "   patched tess dispatcher with plugin-fallback"
    else
      echo "   ERROR: could not find tess's '*)' arm to patch — is this an expected tess version?"
      echo "   Add manually to bin/tess, at the top of the '*)' case arm:"
      echo '     if [ -n "$cmd" ] && command -v "_tess-$cmd" >/dev/null 2>&1; then exec "_tess-$cmd" "$@"; fi'
      exit 1
    fi
  fi
else
  echo "   WARN: tess not on PATH — install tess first (its install.sh), then re-run this."
fi

# 4) ensure node deps for the wrapped tools
for d in "$TESS_QUICKMAIL_DIR" "$TESS_BRIEFER_DIR"; do
  if [ -f "$d/package.json" ] && [ ! -d "$d/node_modules" ]; then
    echo "   npm install in $d …"
    ( cd "$d" && npm install --silent ) || echo "     (npm install failed — run it manually)"
  fi
done

cat <<EOF

==> done. Try:
     tess email -h
     tess email you@x.com "hi" "body" --preview
     tess meeting-briefer status
     tess meeting-briefer doctor

   First-time meeting-briefer setup:
     tess meeting-briefer oauth   →   verify   →   install
EOF
