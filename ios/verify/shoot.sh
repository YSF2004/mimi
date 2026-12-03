#!/bin/zsh
# Design-review screenshots on the iPhone 16 Pro simulator (debug build). Run on the Mac.
#   ios/verify/shoot.sh build                    build and install
#   ios/verify/shoot.sh <name> [launch args…]    launch with args, screenshot to ios/verify/shots/<name>.png
# Launch args (debug builds only, see RootView in MimiApp.swift):
#   -mimiTab browse|list   -mimiListMode week|pantry   -mimiMeal <meal id>   -mimiCompare <meal id>
#   Onboarding is skipped automatically. Set SHOT_WAIT=5 for a longer wait before the screenshot.
set -e
SIM=CF95A60F-A896-4037-8401-70874F9835BB
APP_ID=com.ysf2004.mimi
cd "${0:A:h}/.."
xcrun simctl boot $SIM 2>/dev/null || true
if [[ "$1" == "build" ]]; then
  xcodebuild -project Mimi.xcodeproj -scheme Mimi -configuration Debug \
    -destination "id=$SIM" -derivedDataPath /tmp/mimi-dd -quiet build 2>&1 | grep -E "error" | head -20 || true
  xcrun simctl install $SIM /tmp/mimi-dd/Build/Products/Debug-iphonesimulator/Mimi.app
  exit 0
fi
name=$1; shift
mkdir -p verify/shots
xcrun simctl terminate $SIM $APP_ID 2>/dev/null || true
xcrun simctl launch $SIM $APP_ID -mimiSkipOnboarding YES "$@" >/dev/null
sleep ${SHOT_WAIT:-3}
xcrun simctl io $SIM screenshot verify/shots/$name.png >/dev/null 2>&1
sips -Z 900 verify/shots/$name.png >/dev/null
echo verify/shots/$name.png
