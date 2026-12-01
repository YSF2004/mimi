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
2. Tonight:
   - The swap card.
   - Swipe the card both ways.
   - The takeout strip.
   - The source and date label on prices.
3. Tonight's "…" menu: open each item.
   - This week
   - Month receipt
   - Pantry
   - Takeout
   - About
   - Sounds toggle
   - Share
4. Choose tonight's swap and open Compare. Tap Choose, then check that the savings were recorded.
5. Open the List tab.
   - Tonight list: check one item and swipe another to "At home". Check the pantry prompt and the at-home section.
   - This week: the empty state, then the plan after adding two meals from meal pages.
6. Open cook mode from a meal. Step through to Done, then check the after-dinner close-out and the reminder offer.
7. Open Browse.
   - The craving shortcuts.
   - The smart-pick badges.
   - The "From my kitchen" chip, after marking a few pantry staples.
   - The floating list bar.
   - Open one of the new meals, for example Shrimp tacos or Kung pao chicken, and confirm its photo loads.
8. Open the Pantry screen: toggle staples on and off.
9. Open the Month receipt after one or two swaps, and the share sheet image.
10. Dark mode: repeat Tonight, Browse, List and Meal detail.
11. Largest Dynamic Type (accessibility XXL): repeat Tonight and List.
12. Widget: add it to the home screen in small and medium sizes. Then open `mimi://tonight` and `mimi://week` with `xcrun simctl openurl`.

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
