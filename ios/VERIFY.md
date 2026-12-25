# Verify Mimi on the Mac

Instructions for a Claude Code session on the Mac, which has Xcode and XcodeBuildMCP.
The app was written in a cloud session that can only check that the Swift parses. It has never type-checked or seen these screens.
Your job is to build the app, fix what doesn't compile, walk every screen, and report back with screenshots.

## 1. Build

1. `git pull` in the repo, then `cd ios && xcodegen generate`. Regenerating is required because the widget target and new assets aren't in the old project.
2. Call `session_show_defaults`. Set the project to `ios/Mimi.xcodeproj`, the scheme to `Mimi`, and the simulator to a recent iPhone (iPhone 16 or newer).
3. Run `build_run_sim`.
4. Fix every compile error and warning in the app and widget code.
   - Keep each fix as small as possible: correct the types and APIs, don't redesign.
   - If App Group or signing blocks the widget on the simulator, set automatic signing. If it still fails, note it in the report and move on.
5. Run the MimiCore tests: `cd ios/MimiCore && swift test`. All of them should pass.

## 2. Walk every screen

Start with a fresh install: erase the simulator, or delete the app first.
For each step, take a screenshot and save it as `ios/verify/screens/NN-name.png`, numbered in order. Use deviceScaleFactor 1, or the simulator's default.
Use light mode unless the step says otherwise.

1. Onboarding: every step, including the preferences screen.
2. Choice:
   - Today's pick, then swipe through the dinners to the end card.
   - The price a serving, with its source and date line.
3. Choice's gear: Settings. Open each row (goal and foods to skip, always at home, where you shop, your prices, about) and flip Sounds.
4. Tap the dish to open its page: price a serving, ingredients with servings, steps, "Cook it step by step". Tap Make my list.
5. Open the List tab.
   - Tap one item, swipe another right ("Got it") and a third left ("At home"). Scroll and check the large title tucks into the bar. Check the pantry prompt and the at-home section.
6. Close the list: Choice still shows dishes, and the one you picked says "On your list · Open it". Open cook mode from the list or the dish page and step through to Done.
7. Open Browse.
   - The craving shortcuts.
   - The "From my kitchen" chip, after marking a few pantry staples.
   - The floating list bar.
   - Open one of the new meals, for example Shrimp tacos or Kung pao chicken, and confirm its photo loads.
8. Open the Pantry screen: toggle staples on and off.
9. Share the list from the list and check the text: pack prices, the register total, the source line.
10. Dark mode: repeat Tonight, Browse, List and Meal detail.
11. Largest Dynamic Type (accessibility XXL): repeat Tonight and List.
12. Widget: add it to the home screen in small and medium sizes. Then open `mimi://tonight` with `xcrun simctl openurl`.
    Tap the medium widget's **Make my list** (or open `mimi://make-list`): it makes today's list, or opens the
    list that's already there. Switch the Home Screen to Tinted (long-press, Edit, Customize): photos stay
    photos, in grey and the tint, and the app icon turns to its tinted tomato; Dark shows the dark icon.
13. Motion: run `ios/verify/shoot.sh tour`. It records the simulator while `MimiUITests/TransitionTour` walks
    through the transitions (the feed, photo to dish and back, the list growing out of its button and
    shrinking back, a tick, Browse, the list bar), then cuts each one into a contact sheet,
    `ios/verify/shots/tour-NN-<step>.png`, 12 frames a second. Look for words shown twice in a crossfade,
    flashes, hard cuts and anything that jumps. For a closer look at one moment, run `verify/frames.swift`
    again with `FRAMES_ONLY`, `FRAMES_FPS`, `FRAMES_FROM` and `FRAMES_SPAN` (see the top of the script).

14. Lock Screen: run `ios/verify/shoot.sh uitest LiveActivityTests`. It ticks off an item in the app,
    opens Notification Center, taps **Got it** on the shop's Live Activity, and checks that the app's
    list counts it. Screenshots: `ios/verify/shots/live-activity-lockscreen*.png`. For every state
    side by side, take `shoot.sh activity -mimiSkipOnboarding YES -mimiActivity YES`.
15. Ways in from outside the app: run `ios/verify/shoot.sh uitest SurfacesTests`. It opens
    mimi://make-list, asks Siri "What’s today’s pick in mimi" (the answer names the dish and says its
    price is estimated, with the month), taps **Make my list** on Siri's card under that answer (skipped
    where Siri draws only the spoken answer, as the simulator does), adds **Open my list** to Control Center and the medium widget to the Home Screen if they aren't
    there, and checks that each one leads to the list. The first Siri question accepts the one-time
    "Turn on mimi shortcuts with Siri?" card.

## 3. Report

Write `ios/verify/REPORT.md` with these four parts:

- **Build:** what failed to compile and how you fixed it, one line each.
- **Broken:** anything that crashes, doesn't respond, shows wrong data, or is clipped or overlapping. Include the screenshot file name for each.
- **Rough:** anything that works but looks or feels off, such as spacing, contrast, confusing copy, or features that are hard to find. Include screenshot names.
- **Honesty check:**
  - Every price shows its source and date.
  - The allergen note "Check labels for allergens." appears on lists and meals.
  - Nothing claims health or diet suitability.
  - The grocery list is never behind a paywall.

## 4. Commit

- Commit the build fixes, the screenshots and `REPORT.md` as separate commits on `main`, then push.
- Don't change meal data in `MimiCore/Sources/MimiCore/Fixtures.swift`. The cloud session is still adding the last three meals there.
- Don't redesign anything. Report it instead.
