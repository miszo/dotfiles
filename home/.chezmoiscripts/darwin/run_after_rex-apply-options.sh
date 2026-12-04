#!/bin/bash
# vim: syntax=sh

# Runs after every chezmoi apply: links rex into ~/.local/bin, then re-applies the
# synced Rex app settings from ~/.config/rex/options.lua. The Rex app accepts the
# settings only with Remote Control on (Settings > General). Without it, or when Rex is not running, the script prints a
# note and exits 0 so the rest of chezmoi apply is unaffected.

set -uo pipefail

rex="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
[[ -x "$rex" ]] || exit 0

# Rex clients that connect over ssh:// (such as Rex for iOS) look for rex on the
# ssh PATH or in ~/.local/bin; the app keeps it inside its bundle.
mkdir -p "$HOME/.local/bin"
ln -sfn "$rex" "$HOME/.local/bin/rex"

# Load the options.lua that chezmoi just wrote; skip when no server is running.
if ! "$rex" --autostart=false config reload >/dev/null 2>&1; then
  echo "Rex: server not running, Apply Options skipped"
  exit 0
fi

if out=$("$rex" --autostart=false 'do' apply_options 2>&1); then
  echo "Rex: Apply Options done"
else
  echo "Rex: Apply Options skipped: ${out#Error: }"
fi
exit 0
