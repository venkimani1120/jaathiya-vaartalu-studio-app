#!/usr/bin/env bash
# Publishes one mobile build as a GitHub Release, so anyone can download it without a GitHub account. The newspaper
# website's Downloads page lists these releases (jaathiya-vaarthalu repo, backend/src/apps.js reads the file names).
# Called by the mobile workflows after a successful build on main with the production server (see their last step).
#
# Usage: release.sh <app> <platform> <built file>
#   app       admin | reporter | studio
#   platform  android (the .apk) | ios-simulator (zipped .app for the iPhone Simulator) | ios (signed .ipa)
# The file is published as jv-<app>-<platform>.<ext>, e.g. jv-admin-android.apk, under the tag
# <app>-<platform>-<YYYYMMDD>-<run number>-<attempt> (India date). Needs GH_TOKEN and `contents: write`.
set -euo pipefail
app=$1 platform=$2 file=$3

case "$app" in
  admin) title="Admin app" ;;
  reporter) title="Reporter app" ;;
  studio) title="Studio (E-paper) app" ;;
  *) echo "::error::unknown app $app"; exit 1 ;;
esac
case "$platform" in
  android) what="Android" ext=apk how="Download the .apk on the phone and open it to install (allow installs from the browser when asked)." ;;
  ios-simulator) what="iPhone Simulator" ext=zip how="For the iPhone Simulator in Xcode on a Mac: unzip and drag the app onto the simulator. It does not install on iPhones." ;;
  ios) what="iPhone" ext=ipa how="Installs only on the iPhones registered for this build (or comes through TestFlight)." ;;
  *) echo "::error::unknown platform $platform"; exit 1 ;;
esac

day=$(TZ=Asia/Kolkata date +%Y-%m-%d)
tag="$app-$platform-$(TZ=Asia/Kolkata date +%Y%m%d)-$GITHUB_RUN_NUMBER-$GITHUB_RUN_ATTEMPT"
asset="$RUNNER_TEMP/jv-$app-$platform.$ext"
cp "$file" "$asset"

gh release create "$tag" "$asset" \
  --repo "$GITHUB_REPOSITORY" \
  --target "$GITHUB_SHA" \
  --title "$title · $what · $day" \
  --notes "$title for $what, built from ${GITHUB_SHA:0:7} on main ($day). $how" \
  --latest=false
echo "Released $tag: $(basename "$asset")"
