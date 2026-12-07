#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bash ../scripts/check-menubar-lines.sh
swift build -c release >&2
bin_path=$(swift build -c release --show-bin-path)

app="$PWD/dist/Quota AXI.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 0755 "$bin_path/QuotaAXIMenu" "$app/Contents/MacOS/QuotaAXIMenu"
marks=QuotaAXIMenu_QuotaAXIMenu.bundle
ditto "$bin_path/$marks" "$app/Contents/Resources/$marks"
install -m 0644 Quota-Mac-Asset-Kit/AppIcon/Quota.icns "$app/Contents/Resources/Quota.icns"
install -m 0644 Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >&2
codesign --force --sign - "$app" >&2
printf '%s\n' "$app"
