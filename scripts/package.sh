#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(tr -d '[:space:]' < VERSION)

notarize() {
  [[ -n "${SIGN_IDENTITY:-}" ]] || return 0
  local auth=(--keychain-profile "${NOTARY_PROFILE:-}")
  [[ -n "${NOTARY_PROFILE:-}" ]] || auth=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
  xcrun notarytool submit "$1" "${auth[@]}" --wait --timeout 2h --output-format json > build/notary.json
  grep -q '"status" *: *"Accepted"' build/notary.json || {
    cat build/notary.json >&2
    local id; id=$(sed -nE 's/.*"id" *: *"([^"]+)".*/\1/p' build/notary.json)
    [[ -n "$id" ]] && xcrun notarytool log "$id" "${auth[@]}" >&2
    exit 1
  }
}
ARCHS="${ARCH:-arm64 x86_64}"
rm -f build/SoHopAI-*.zip build/SoHopAI-*.dmg build/Cicada-*.zip build/Cicada-*.dmg build/LiveSubs-*.zip build/LiveSubs-*.dmg build/checksums.txt
rm -rf build/dmg && mkdir -p build/dmg

for A in $ARCHS; do
  if [[ "$A" == "x86_64" ]]; then
    SUFFIX="macOS-Intel"
  else
    SUFFIX="macOS-AppleSilicon"
  fi
  NAME="SoHopAI-$VERSION-$SUFFIX"

  ARCH="$A" RELEASE=1 scripts/build.sh
  APP=build/Cicada.app
  ID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Contents/Info.plist")
  [[ "$ID" == com.sherwinvn.sohopai ]] || { echo "Not a release build: $ID" >&2; exit 1; }

  ditto -c -k --keepParent "$APP" "build/$NAME.zip"
  if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    notarize "build/$NAME.zip"
    xcrun stapler staple -q "$APP"
    rm "build/$NAME.zip" && ditto -c -k --keepParent "$APP" "build/$NAME.zip"
  fi

  if [[ ! -f build/dmg/background.tiff ]]; then
    RENDER_BIN="$APP/Contents/MacOS/Cicada"
    if [[ "$A" != "$(uname -m)" ]]; then
      swift build -c release --product Cicada
      RENDER_BIN="$(swift build -c release --show-bin-path)/Cicada"
    fi
    "$RENDER_BIN" --render-dmg-background build/dmg/background.png 1
    "$RENDER_BIN" --render-dmg-background build/dmg/background@2x.png 2
    tiffutil -cathidpicheck build/dmg/background.png build/dmg/background@2x.png -out build/dmg/background.tiff 2>/dev/null
  fi

  STAGE=build/dmg/stage
  MOUNT=build/dmg/mount
  rm -rf "$STAGE" "$MOUNT" build/dmg/rw.dmg
  mkdir -p "$STAGE/.background" "$MOUNT"
  cp -R "$APP" "$STAGE/Sổ Họp AI.app"
  ln -s /Applications "$STAGE/Applications"
  cp build/dmg/background.tiff "$STAGE/.background/background.tiff"
  cp "$APP/Contents/Resources/AppIcon.icns" "$STAGE/.VolumeIcon.icns"
  hdiutil create -quiet -srcfolder "$STAGE" -volname "Sổ Họp AI" -fs HFS+ -format UDRW -ov build/dmg/rw.dmg
  hdiutil attach -quiet -readwrite -noverify -noautoopen -nobrowse -mountpoint "$MOUNT" build/dmg/rw.dmg
  SetFile -a C "$MOUNT" 2>/dev/null || true
  if [[ -z "${CI:-}" ]]; then
    MOUNT_ABS="$(cd "$MOUNT" && pwd)"
    osascript - "$MOUNT_ABS" <<'OSA' >/dev/null 2>&1 || true
on run argv
  tell application "Finder"
    set d to (POSIX file (item 1 of argv) as alias)
    open d
    set w to container window of d
    set current view of w to icon view
    set toolbar visible of w to false
    set statusbar visible of w to false
    set bounds of w to {200, 120, 840, 640}
    set opts to icon view options of w
    set arrangement of opts to not arranged
    set icon size of opts to 108
    set background picture of opts to file ".background:background.tiff" of d
    set position of item "Sổ Họp AI.app" of d to {170, 175}
    set position of item "Applications" of d to {470, 175}
    close w
    open d
    update d without registering applications
    delay 1
    close w
  end tell
end run
OSA
    [[ -f "$MOUNT/.DS_Store" ]] && cp "$MOUNT/.DS_Store" Resources/dmg/DS_Store
  elif [[ -f Resources/dmg/DS_Store ]]; then
    cp Resources/dmg/DS_Store "$MOUNT/.DS_Store"
  fi
  sync
  hdiutil detach -quiet "$MOUNT"
  hdiutil convert -quiet build/dmg/rw.dmg -format UDZO -imagekey zlib-level=9 -ov -o "build/$NAME.dmg"
  if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" --timestamp "build/$NAME.dmg"
    notarize "build/$NAME.dmg"
    xcrun stapler staple -q "build/$NAME.dmg"
  fi
  rm -rf "$STAGE" "$MOUNT" build/dmg/rw.dmg
done

rm -f build/notary.json
(cd build && shasum -a 256 SoHopAI-*.dmg SoHopAI-*.zip > checksums.txt)
echo "Packaged:"
ls -lh build/SoHopAI-*.dmg build/SoHopAI-*.zip build/checksums.txt
