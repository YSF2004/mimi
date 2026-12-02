# Re-check after the report fixes

These are the fixes for `REPORT.md`. They were made in the cloud session, which can't type-check SwiftUI, so build first.

1. `git pull`, then `cd ios && ~/.local/xcodegen/xcodegen/bin/xcodegen generate`. This regeneration is needed because of the new file `Mimi/App/SwipeBack.swift`.
2. Build and run with XcodeBuildMCP, and fix any compile errors with the smallest change that works.
3. Run `cd ios/MimiCore && swift test`. Expect 72 tests and 0 failures.
4. Take screenshots into `ios/verify/screens/recheck/`. Keep the numbers below.

| # | Check | Was |
|---|---|---|
| 01 | Onboarding: all 3 steps. No "…" anywhere, and the full allergy caveat shows. | Broken 5 |
| 02 | Tonight, scrolled down a little: espresso behind the clock, and the tab bar dark too. | Broken 6, Rough |
| 03 | Browse cards: "48g protein" is complete, with no big gap above it. | Broken 4 |
| 04 | Meal page: round Back and heart on the photo. "Illustrative photo" sits on the craving line. Swipe from the left edge still goes back. | Broken 3, Rough |
| 05 | Month receipt sheet: no unreadable title. The footer names Oct and Nov 2026. | Broken 8, Honesty |
| 06 | Tonight list with rice and eggs at home: the floating bar's "N LEFT" matches the list's "N of N items left". | Broken 10 |
| 07 | List rows: sample-priced rows say "Sample price · Nov 2026". | Honesty |
| 08 | A swap with more protein (Sesame tofu → Egg & edamame): "+4g more", not "118% kept". | Rough |
| 09 | Tonight's More options → Add to this week shows a confirmation toast. | Rough |
| 10 | This week: tap × on a dinner, then Undo puts it back in the same place. Check the empty-state copy too. | Rough |
| 11 | Accessibility XXXL: Tonight and List. Rows stack instead of breaking words, and text stops growing at AX3. | Broken 7 |
| 12 | Dark mode: Tonight, Browse, Meal page. | Regression check |

Append a short "Re-check" section to `REPORT.md`, with pass or fail for each number. Then commit and push to `main` (`git pull --rebase` first).

Still known and not fixed yet: the segmented control doesn't scale with text size, the two unlabeled accessibility elements, and the widget needs adding by hand.
