# Re-check, round 2

Round 1's results are in `REPORT.md` under "Re-check (after commit 4e6e3d3)". This round covers two things: the two items that failed there, and the new real store prices.

1. `git pull`, then `cd ios && ~/.local/xcodegen/xcodegen/bin/xcodegen generate`.
2. Build and run with XcodeBuildMCP, and fix any compile errors with the smallest change that works.
3. Run `cd ios/MimiCore && swift test`. Expect 74 tests and 0 failures.
4. Take screenshots into `ios/verify/screens/recheck2/`. Keep the numbers below.

| # | Check | Was |
|---|---|---|
| 01 | Tonight, scrolled so the photo title is at the top: a solid espresso band sits behind the clock. Check at default text size and at AX3. | Round 1, item 02 |
| 02 | This week with one dinner: tap ×. A "Removed … · Undo" toast shows over the empty state and stays about 6 s. Tap Undo and the dinner comes back. | Round 1, item 10 |
| 03 | This week with three dinners: remove the middle one, then Undo. It returns in the middle. | Round 1, item 10 |
| 04 | Onboarding step 3: the allergy caveat is above the food tiles, visible without scrolling. | Round 1, item 01 note |
| 05 | List with a meal that uses pasta, feta or butter, such as Broccoli & white bean pasta: those rows say "Store price · median of N". | New: store prices |
| 06 | A list footer and a meal-page footer name "store prices (Open Prices, Dec 2025–Nov 2026)". | New: store prices |
| 07 | About → prices: the Open Prices paragraph and its credit. | New: store prices |
| 08 | Prices screen (edit prices): store-priced items show "US store median · N prices, Dec 2025–Nov 2026". | New: store prices |
| 09 | Browse: search "tex mex" and "high protein". Both return meals. | New: search |
| 10 | List tab: the Tonight / This week switch is a tomato pill, and at AX3 it grows with the text. | New: switch |

Add a "Re-check 2" section to `REPORT.md` with pass or fail for each number. Then `git pull --rebase origin main` and push to `main`.
