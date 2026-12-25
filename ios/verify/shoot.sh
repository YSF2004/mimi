#!/bin/zsh
# Design-review screenshots on the iPhone 16 Pro simulator (debug build). Run on the Mac.
#   ios/verify/shoot.sh build                    build and install (background priority, so audio and
#                                                the rest of the Mac stay responsive)
#   ios/verify/shoot.sh done                     shut the simulator down when finished, and stop its
#                                                background services (its audio service otherwise keeps
#                                                the Mac's speakers open, which can crackle)
#   ios/verify/shoot.sh <name> [launch args…]    launch with args, screenshot to ios/verify/shots/<name>.png
# Launch args (debug builds only, see RootView in MimiApp.swift):
#   -mimiTab browse|list   -mimiMeal <meal id>   (the dish page)
#   -mimiSwap tab|sheet|today|clear   (today's pick on the list: on the List tab, in the sheet, or closed on Choice; clear undoes it)
#   -mimiFresh YES   (no dinner picked, no list)
#   -mimiCheck <n>   -mimiCook <meal id>   -mimiOnboarding YES   -mimiSheet settings|about   -mimiPrices YES   -mimiServings <1–8>
#   -mimiWidgets YES   (every widget size)   -mimiRegion northeast|midwest|south|west|us
#   ios/verify/shoot.sh uitest <Class[/test]>    one UI test, e.g. FlowTests (prints FLOW and VO lines)
#   ios/verify/shoot.sh audit                    Apple's accessibility audit on the main screens (UI tests)
#   ios/verify/shoot.sh tour                     record the simulator while MimiUITests/TransitionTour walks
#                                                through the transitions; each one becomes a contact sheet,
#                                                verify/shots/tour-NN-<step>.png (12 frames a second)
#   Onboarding is skipped, app sounds are muted and the simulator's audio helper is stopped automatically. Set SHOT_WAIT=5 for a longer wait before the screenshot, SHOT_FULL=1 for full size.
set -e
# Another simulator with SIM=<udid>, e.g. the iPhone 16 Pro Max for App Store screenshots, or the
# iPhone 18 Pro on iOS 27.2 (31CEBAB2-2570-4DD3-A2C0-6EF13EE2582F) to see the Liquid Glass look.
SIM=${SIM:-CF95A60F-A896-4037-8401-70874F9835BB}
APP_ID=com.ysf2004.mimi
cd "${0:A:h}/.."
if [[ "$1" == "done" ]]; then
  xcrun simctl shutdown all 2>/dev/null || true
  # The simulator's audio, rendering and streaming helpers outlive the device; the audio one keeps
  # the Mac's output open. They start again on their own the next time a simulator boots.
  # They ignore a polite stop while the simulator stack is warm, so ask, then force.
  for helper in SimAudioProcessorService SimRenderServer SimStreamProcessorService; do
    pkill -f $helper || true
  done
  sleep 1
  for helper in SimAudioProcessorService SimRenderServer SimStreamProcessorService; do
    pkill -9 -f $helper || true
  done
  exit 0
fi
xcrun simctl boot $SIM 2>/dev/null || true
# The simulator's audio helper opens the Mac's speakers as soon as a device boots, and you can hear it.
# Nothing here needs sound (the app is muted too), so stop it now and again after each launch.
silence() { pkill -9 -f SimAudioProcessorService 2>/dev/null || true; }
silence
# Builds run at full speed. MIMI_GENTLE=1 runs them at background priority on 2 cores instead:
# slower, but a full-speed build can starve coreaudiod and make the speakers crackle.
if [[ -n "$MIMI_GENTLE" ]]; then XB=(taskpolicy -b xcodebuild -jobs 2); else XB=(xcodebuild); fi
if [[ "$1" == "build" ]]; then
  # Regenerate Mimi.xcodeproj from project.yml (XcodeGen, installed in ~/.local/bin), so new files are picked up.
  XCODEGEN=$(command -v xcodegen || echo "$HOME/.local/bin/xcodegen")
  [[ -x "$XCODEGEN" ]] && "$XCODEGEN" generate --quiet --spec project.yml
  "${XB[@]}" -project Mimi.xcodeproj -scheme Mimi -configuration Debug \
    -destination "id=$SIM" -derivedDataPath /tmp/mimi-dd -quiet build 2>&1 | grep -E "error" | head -20 || true
  xcrun simctl install $SIM /tmp/mimi-dd/Build/Products/Debug-iphonesimulator/Mimi.app
  exit 0
fi
if [[ "$1" == "uitest" ]]; then
  # One UI test class or method, e.g. FlowTests or FlowTests/testSwapToList.
  "${XB[@]}" -project Mimi.xcodeproj -scheme Mimi -configuration Debug \
    -destination "id=$SIM" -derivedDataPath /tmp/mimi-dd test -only-testing:MimiUITests/$2 2>&1 \
    | grep -E "^(FLOW|VO|AUDIT|REVIEW) |error:|Test Case .*(passed|failed)|TEST (SUCCEEDED|FAILED)" || true
  exit 0
fi
if [[ "$1" == "tour" ]]; then
  # Stills can't show motion: record the whole tour, then cut each step's first 2 seconds into frames.
  mkdir -p verify/shots
  rm -f verify/shots/tour*(N)
  xcrun simctl io $SIM recordVideo --codec=h264 --force verify/shots/tour.mp4 2> verify/shots/tour.log &
  recorder=$!
  # The video's first second is when recording really starts, not when the command ran.
  for i in {1..50}; do grep -q "Recording started" verify/shots/tour.log 2>/dev/null && break; sleep 0.2; done
  start=$(python3 -c 'import time; print(time.time())')
  TEST_RUNNER_MIMI_TOUR=1 "${XB[@]}" -project Mimi.xcodeproj -scheme Mimi -configuration Debug \
    -destination "id=$SIM" -derivedDataPath /tmp/mimi-dd test -only-testing:MimiUITests/TransitionTour 2>&1 \
    | grep -E "^TOUR |error:|Test Case .*(passed|failed|skipped)" | tee verify/shots/tour.txt || true
  kill -INT $recorder; wait $recorder 2>/dev/null || true
  # Kept for a closer look later: swift verify/frames.swift … $(awk '/^START/{print $2}' verify/shots/tour.txt) …
  echo "START $start" >> verify/shots/tour.txt
  swift verify/frames.swift verify/shots/tour.mp4 verify/shots/tour.txt $start verify/shots 2>&1 | grep -E "^FRAMES|error" || true
  exit 0
fi
if [[ "$1" == "audit" ]]; then
  # Apple's accessibility audit on each main screen (MimiUITests). AUDIT lines are real issues;
  # REVIEW lines (contrast, clipped text) are pixel checks to confirm by eye.
  shift
  "${XB[@]}" -project Mimi.xcodeproj -scheme Mimi -configuration Debug \
    -destination "id=$SIM" -derivedDataPath /tmp/mimi-dd test -only-testing:MimiUITests "$@" 2>&1 \
    | grep -E "AUDIT|REVIEW|error:|Test Case .*(passed|failed)|TEST (SUCCEEDED|FAILED)|Executed" || true
  exit 0
fi
name=$1; shift
mkdir -p verify/shots
xcrun simctl terminate $SIM $APP_ID 2>/dev/null || true
xcrun simctl launch $SIM $APP_ID -mimiSkipOnboarding YES -mimiMute YES "$@" >/dev/null
silence
sleep ${SHOT_WAIT:-3}
silence
xcrun simctl io $SIM screenshot verify/shots/$name.png >/dev/null 2>&1
# Smaller for design review; SHOT_FULL=1 keeps full size (App Store screenshots).
[ -n "$SHOT_FULL" ] || sips -Z 900 verify/shots/$name.png >/dev/null
echo verify/shots/$name.png
