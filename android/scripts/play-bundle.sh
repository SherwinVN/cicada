#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=..
afconvert -f WAVE -d LEI16@16000 -c 1 "$root/Resources/sample/sample.m4a" app/src/main/assets/sample.wav
mkdir -p build

ks="${CICADA_KEYSTORE:-$HOME/.cicada-android/release.jks}"
if [ ! -f "$ks" ]; then
  echo "Chưa có keystore ký phát hành tại $ks. Chạy android/scripts/keystore.sh trước." >&2
  exit 1
fi

export PLAY_STORE=1
export APP_ID="${APP_ID:-com.sherwinvn.sohopai}"
export CICADA_KEYSTORE="$ks"
[ -n "${CICADA_KEYSTORE_PASSWORD:-}" ] || CICADA_KEYSTORE_PASSWORD=$(security find-generic-password -s cicada-android-release -w)
export CICADA_KEYSTORE_PASSWORD

scripts/gradle.sh :app:bundleRelease
ver=$(tr -d '[:space:]' < "$root/VERSION")
out="build/SoHopAI-${ver}-play.aab"
cp app/build/outputs/bundle/release/app-release.aab "$out"
echo "$out ($(du -h "$out" | cut -f1)) — applicationId=$APP_ID"
