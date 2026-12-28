#!/bin/bash
set -euo pipefail

driver=org.pqrs.Karabiner-VirtualHIDDevice-Daemon
keyboard=dev.kanata.kanata
daemon='/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon'
base='/Library/Application Support/dev.kanata.kanata'
jobs=/Library/LaunchDaemons
config="$HOME/.config/kanata/kanata.kbd"
version=9.1.0
package=org.pqrs.Karabiner-DriverKit-VirtualHIDDevice

fail() { echo "$*" >&2; exit 1; }
loaded() { launchctl print "system/$1" >/dev/null 2>&1; }
stop() {
  if loaded "$1"; then sudo launchctl bootout "system/$1"; fi
}

show_status() {
  pkgutil --pkg-info "$package" || true
  systemextensionsctl list | grep -F "$package" || true
  for job in "$driver" "$keyboard"; do
    launchctl print "system/$job" 2>/dev/null | grep -E '^[[:space:]](state =|pid =|last exit code)' | sed "s/^/$job /" || echo "$job unavailable"
  done
  tail -n 12 /var/log/kanata.log || true
}

check_ownership() {
  local job
  for job in "$driver" "$keyboard"; do
    if [[ -e "$jobs/$job.plist" ]]; then
      grep -Eq 'Managed by kanata(-setup)?\.sh' "$jobs/$job.plist" || fail "Unmanaged job: $job"
    elif loaded "$job"; then
      fail "Unmanaged running job: $job"
    fi
  done
  if [[ -e "$base" && ! -f "$base/.managed" ]]; then fail "Unmanaged directory: $base"; fi
}

uninstall_services() {
  check_ownership
  stop "$keyboard"
  stop "$driver"
  sudo rm -f "$jobs/$keyboard.plist" "$jobs/$driver.plist" "$base/kanata" "$base/kanata.kbd" "$base/.managed"
  if [[ -d "$base" ]]; then sudo rmdir "$base"; fi
}

install_driver() {
  local installed
  installed=$(pkgutil --pkg-info "$package" 2>/dev/null | awk '/^version:/ {print $2}' || true)
  if [[ -n $installed && $installed != "$version" ]]; then fail "Review installed VirtualHID $installed before changing versions"; fi
  if [[ -z $installed || ! -x $daemon ]]; then
    curl -fsSL "https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases/download/v$version/Karabiner-DriverKit-VirtualHIDDevice-$version.pkg" -o "$tmp/driver.pkg"
    echo "09a649b8e9ff942ad8ca814f88b5f44fc4c6b8f760de10a4fc093262093a3409  $tmp/driver.pkg" | shasum -a 256 -c -
    sudo installer -pkg "$tmp/driver.pkg" -target /
  fi
  if ! systemextensionsctl list | grep -F "$package" | grep -F '[activated enabled]' >/dev/null; then
    sudo /Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager activate
    fail 'Approve the driver in System Settings, then rerun installation'
  fi
}

write_job() {
  local label=$1 program=$2 args=$3 log=$4
  cat > "$tmp/$label.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!-- Managed by kanata.sh -->
<plist version="1.0"><dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>$program</string>$args</array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>StandardOutPath</key><string>/var/log/$log.log</string>
  <key>StandardErrorPath</key><string>/var/log/$log.log</string>
</dict></plist>
EOF
  plutil -lint "$tmp/$label.plist"
}

deploy_services() {
  local bin job
  check_ownership
  bin=$(command -v kanata) || fail 'Install Kanata with Homebrew first'
  "$bin" --check --no-wait --cfg "$config"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  if [[ $1 == install ]]; then
    install_driver
  elif [[ ! -f "$jobs/$keyboard.plist" || ! -f "$jobs/$driver.plist" ]]; then
    fail 'Run just kanata-install first'
  fi
  [[ -x $daemon ]] || fail 'VirtualHID daemon missing'
  write_job "$driver" "$daemon" '' karabiner-vhid-daemon
  write_job "$keyboard" "$base/kanata" "<string>--no-wait</string><string>--port</string><string>127.0.0.1:5829</string><string>--cfg</string><string>$base/kanata.kbd</string>" kanata

  if launchctl print "gui/$(id -u)/sh.brew.kanata" >/dev/null 2>&1; then
    brew services stop kanata
  fi
  stop "$keyboard"
  stop "$driver"
  sudo install -d -o root -g wheel -m 755 "$base"
  sudo touch "$base/.managed"
  sudo install -o root -g wheel -m 755 "$bin" "$base/kanata"
  sudo install -o root -g wheel -m 600 "$config" "$base/kanata.kbd"
  for job in "$driver" "$keyboard"; do
    sudo install -o root -g wheel -m 644 "$tmp/$job.plist" "$jobs/$job.plist"
    sudo launchctl bootstrap system "$jobs/$job.plist"
  done
}

case ${1:-} in
  status) show_status ;;
  install|restart) deploy_services "$1" ;;
  uninstall) uninstall_services ;;
  *) fail 'Usage: kanata.sh install | status | restart | uninstall' ;;
esac
