#!/bin/sh
kanata='/Library/Application Support/dev.kanata.kanata/kanata'

current=
change_layer() {
  if [ "$current" = "$1" ]; then return; fi
  current=
  "$kanata" msg --port 127.0.0.1:5829 --timeout-ms 1000 change-layer "$1" || return 1
  current=$1
}

# Hammerspoon owns the write end of stdin. EOF also covers an unexpected exit.
trap 'change_layer base' EXIT
trap 'exit' HUP INT TERM
while IFS= read -r layer; do
  case "$layer" in
    blocked|base) change_layer "$layer" || echo "Cannot select Kanata layer: $layer" >&2 ;;
  esac
done
