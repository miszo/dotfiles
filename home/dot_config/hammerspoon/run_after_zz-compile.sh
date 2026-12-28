#!/bin/sh
set -eu
# Scoped applies process targets in name order, so this must follow tsconfig.json.
exec tsc --project "$HOME/.config/hammerspoon"
