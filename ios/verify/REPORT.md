# Mimi verification report

Run on 2 Dec 2026 on the Mac with Xcode, XcodeBuildMCP and an iPhone 16 Pro simulator (iOS 18.6, locale `en_FR`).
The app was a fresh install, and the walk followed `ios/VERIFY.md`.
Screenshots are in `ios/verify/screens/`, numbered in the order taken. Files with `BUG` in the name show the main wrong-data bug.

## Build

- XcodeGen 2.49.0 regenerated the project, which now includes the widget target. No App Group or signing problems on the simulator.
- `Mimi/App/AppState.swift`: `Snapshot(...)` passed `soundsOn`/`swipeHintSeen` before `weekPlan`…`takeoutCents`, but the struct declares them last. Swift memberwise init needs declaration order, so the build failed with "argument 'weekPlan' must precede argument 'soundsOn'". Fix: reordered the arguments (commit `66e57e5`).
- After that, the app and the widget build with **0 errors and 0 warnings**.
- `cd ios/MimiCore && swift test`: **70 tests, 0 failures**.

## Broken

1. **Fixed:** the list showed the wrong "original" price and inflated savings after you opened any meal page. Meal pages no longer touch `currentMealId`; only `choose` sets it. I checked it in the simulator by choosing Egg & edamame (instead of $2.77, saving $1.57), opening the $7.38 Ahi poke bowl, and confirming both the bar and the list still showed $2.77 and $1.57. `54-FIXED-listbar-keeps-original-after-browsing.png`, `55-FIXED-list-keeps-savings-after-browsing.png`. What I originally found:
   - `MealDetailView` calls `appState.open(meal.id)`, which overwrites `currentMealId`.
   - `ListBar` and `GroceryListView` both use `currentMealId` as "the meal you were going to have".
   - Example: tonight's swap was Chicken fajita bowl ($2.87) → Black bean tacos ($2.03), a saving of $0.84. After merely viewing Shrimp tacos, the list bar said "instead of $3.78". After viewing Beef & broccoli, it said "instead of $5.52", and the list said "You're saving $3.49 tonight". The done stamp then said "Saved $3.49 tonight".
   - The month receipt (ledger) stays correct ($0.84), so only the display is wrong. But it overstates savings on the screen people see most.
   - `35-BUG-listbar-original-price-changed.png`, `39-BUG-listbar-original-price-changed-again.png`, `41-BUG-list-wrong-savings.png`, `42-BUG-list-done-stamp-wrong-savings.png`
2. **Fixed** by the same change: with no meal chosen, the Tonight list now shows its "No list yet" empty state, and the close-out also clears the original. What I originally found: **after the dinner close-out, "Tonight" turned into a meal you only browsed.** Finishing cook mode correctly clears `chosenMealId`. The list then falls back to `currentMealId` and shows Beef & broccoli as "To buy tonight $5.20". Nobody picked that meal. Same root cause as 1. `43-closeout-list-falls-back-to-browsed-meal.png`
3. **Meal page: the "Illustrative photo" badge sits on top of the save heart**, in light and dark. The heart is hard to see and to hit. `33-meal-shrimp-tacos.png`, `48-dark-meal-detail.png`
4. **Browse cards: the first digit of the protein line is clipped** ("48g" shows as "ʻ8g"). There's also a large gap above that line. `30-browse-shortcuts-badges-listbar.png`, `32-browse-smart-pick-badges.png`
5. **Onboarding truncates important text with "…".**
   - The welcome headline "Same craving,…"
   - Each goal's description
   - The preferences warning "This hides meals by ingredient. It isn't an allergy filter…". The allergy caveat is cut off.
   - `01-onboarding-1.png`, `02-onboarding-goal.png`, `03-onboarding-preferences.png`
6. **Tonight: when you scroll, the status-bar clock draws over the meal title** (nothing sits behind it). `09-tonight-source-and-takeout-strip.png`, `12-menu.png`
7. **Largest text size (accessibility XXXL) breaks layouts.**
   - Words split mid-word: "SAVE|D SO FAR", "NIGH|T STRE|AK", "Estimat|ed total", "PRODUC|E", "Sha|re list".
   - Tonight's stats run under the status bar, "TONIGHT" overlaps the title, the title truncates to "Black bean…", and "instead of" spills over the photo.
   - The Tonight/This week segmented control doesn't scale.
   - `50-xxl-list.png`, `51-xxl-tonight.png`
8. **Month receipt sheet: the title "December 2026" is dark text on the dark espresso header**, so it's almost invisible. `15-month-share-sheet.png`, `45-month-receipt-two-swaps.png`
9. **Tonight: the "…" (More options) button can end up under the tab bar.** At one scroll position, tapping it opened the List tab instead. The last list row (Salsa) had the same problem. `11-takeout-strip-filled.png`

10. **The list bar counts items that are already at home.** With rice and eggs in the pantry, the list says "3 of 3 items left" but the floating bar says "YOUR LIST · 6 LEFT". `ListBar` counts every row instead of only the rows to buy. `54-FIXED-listbar-keeps-original-after-browsing.png`, `55-FIXED-list-keeps-savings-after-browsing.png`

## Rough

- **The tab bar stays light while Tonight and onboarding are espresso-dark** in light mode, so the bottom of the screen clashes. `05-tonight-swap-card.png`, `09-…`
- **Takeout price field mixes decimal styles.** It starts as "18.00", and a preset chip writes "18,00" (locale `en_FR`). Saving worked, but typing "18.00" by hand in a comma locale may not parse. `10-takeout-sheet.png`
- **"118% kept"** reads oddly when the swap has *more* protein (22g → 26g). Something like "+4g protein" would be clearer. `46-dark-tonight.png`
- **"Add to this week" from the … menu gives no confirmation.** The only sign is that the item turns into "In this week's plan" next time the menu opens. `13-menu-add-to-week-feedback.png`
- **Removing a meal from This week (the ×) is instant**, with no undo. `29-week-empty.png`
- **This week empty state copy:** "Add swaps from Tonight's ... menu" shows a literal "..." in a sentence. `29-week-empty.png`
- **Compare:** the itemized meal names ("Sesame…", "Egg & edamame…") are cut off behind the fixed Choose button until you scroll. `22-compare.png`
- **Meal page:** the red "Back" sits straight on the photo and is low-contrast. `33-meal-shrimp-tacos.png`, `48-dark-meal-detail.png`
- **The month receipt sheet's title duplicates the receipt's own "December 2026".** `14-month-receipt.png`
- **Tonight's feed changes the craving as well as the swap on "Another swap"** ("Swap 2 of 59" was Sesame tofu → Egg & edamame). That's fine, but the header still says "Craving a Japanese-style bowl?" for whatever comes up, so it feels random rather than "another option for my craving". `06-tonight-swiped-left.png`
- **Search field on Browse:** typing into it did nothing in automation. It may open a separate search screen; worth a manual check.
- **Accessibility labels:**
  - Tonight has an unlabeled button next to "More options".
  - The List's segmented control exposes an empty, unlabeled segment.
  - Both show up as blank in the accessibility tree.
- **Kung pao chicken** sits far right in the Stir fry row and is hard to find. I verified the new-meal photo on Shrimp tacos instead, and it loads. `33-meal-shrimp-tacos.png`

## Not verified

- **Widget on the home screen:** the widget extension builds and is embedded, but I couldn't add it in small and medium sizes with automation. XcodeBuildMCP can only act on element refs, so it can't long-press empty home-screen space to enter edit mode. Needs a manual check.
- **Deep links:**
  - `mimi://week` opens List → This week: `52-deeplink-week.png`.
  - `mimi://tonight` opens Tonight: `53-deeplink-tonight.png`.
  - From outside the app, iOS first asks "Open in mimi?", which is expected.
- **Reminder offer:** it appears once, after the first swap (`08-tonight-reminder-offer.png`). That was before cook mode, so it didn't appear again after dinner, which matches the "offer once" logic.

## Honesty check

- **Every price shows its source and date: mostly, with gaps.**
  - ✅ Tonight receipt, Compare, list footers and meal pages show "US avg (BLS, Oct 2026) + sample prices". BLS-priced items on the list show "US avg · Oct 2026".
  - ❌ Sample-priced rows on the list (Edamame, Scallion, Cabbage, Salsa…) carry no per-row label. The About screen claims "Everything else uses sample prices, labelled as such." `26-list-tonight.png`, `19-about.png`
  - ❌ The month receipt and the "saved so far" card say "Estimated from US average and sample prices" with **no date**. `14-month-receipt.png`, `25-savings-recorded.png`
  - ⚠️ The Shrimp tacos page says "Sample prices · **Nov** 2026" while everything else says Oct 2026. It's dated, but the mismatch looks like a mistake. `34-meal-steps-and-footer.png`
- **"Check labels for allergens." appears on lists and meals: yes** — on the Tonight receipt, list footers (tonight and week), meal pages and About. The onboarding version is truncated (Broken 5).
- **Nothing claims health or diet suitability: one borderline line.** The Egg & edamame rice bowl's Compare note says "**Keeps you near your nutrition goal.**" (`MimiCore/Sources/MimiCore/Fixtures.swift:55`). That implies a dietary goal. I didn't touch it, because VERIFY.md says not to edit meal data. `23-compare-why-mimi-chose.png`. Everything else frames protein and calories as estimates, and About says "Mimi doesn't give medical or dietary advice."
- **The grocery list is never behind a paywall: yes.** I saw no paywall, sign-in or purchase prompt anywhere.

## Re-check (after commit 4e6e3d3)

Run on 2 Dec 2026 on the same iPhone 16 Pro simulator (iOS 18.6, locale `en_FR`), fresh install, following `ios/verify/RECHECK.md`. Screenshots are in `ios/verify/screens/recheck/`.

**Build:** XcodeGen regenerated the project with the new `SwipeBack.swift`. The app and widget build with **0 errors and 0 warnings**, so no fixes were needed. `swift test`: **72 tests, 0 failures**.

| # | Check | Result | Notes |
|---|---|---|---|
| 01 | Onboarding, no "…", full allergy caveat | **Pass** | All three steps show full text, and the headline reads "Same craving, a smarter version." The allergy sentence is complete ("…It isn't an allergy filter, so always check labels.") but sits below the fold on step 3, behind the fixed button, so you have to scroll to see it. `01a`–`01c` |
| 02 | Espresso behind the clock, dark tab bar | **Fail (half)** | The tab bar is dark now ✓. But when Tonight scrolls, the clock still draws over the photo title ("TONIGHT / Egg & edamame…"), so there's no espresso band behind the status bar. Also seen in `09`, `11a` and `12a`. `02-tonight-scrolled-clock-and-tabbar.png` |
| 03 | "48g protein" complete, no gap | **Pass** | `03-browse-cards.png` |
| 04 | Round Back and heart; badge on the craving line; edge-swipe back | **Pass / not verified** | The round buttons and the badge placement are right. Swipe-back couldn't be checked: the automation's synthetic edge swipe didn't go back even on Compare, which uses the standard iOS gesture, so this is a tooling limit. Needs a manual check. `04-meal-page-buttons.png` |
| 05 | Month receipt: no unreadable title; footer names Oct and Nov 2026 | **Pass** | Footer: "Estimated from US average (BLS, Oct 2026) and sample (Nov 2026) prices." `05-month-receipt.png` |
| 06 | Bar "N LEFT" matches the list | **Pass** | With rice, eggs and salsa at home: the bar says "5 LEFT" and the list "5 of 5 items left". `06-listbar-count-matches.png` |
| 07 | Sample rows say "Sample price · Nov 2026" | **Pass** | `07-list-sample-price-labels.png` |
| 08 | "+4g more", not "118% kept" | **Pass** | Shown on the Tonight receipt, the meal-page pick and Compare ("+4g more protein"). Note: RECHECK.md names Sesame tofu → Egg & edamame as the example, but that pair *loses* protein (24g → 18g, correctly shown as "75% kept"). The gaining pair is Black bean quesadilla → Black bean tacos (22g → 26g). `08-more-protein-compare.png` |
| 09 | Add to this week shows a toast | **Pass** | "Added to this week · 2 of 7" at the bottom. `09-add-to-week-toast.png` |
| 10 | × then Undo restores in place; empty-state copy | **Fail / inconclusive** | The empty-state copy is fixed ("Add swaps from the More options button on Tonight…") ✓. **Bug:** removing the *last* dinner shows no Undo toast at all; the snapshot right after removal had none, and the empty state replaced the view (`10c`). With two dinners the "Removed … / Undo" toast appears (`10a`), but in two tries tapping Undo didn't bring the dinner back. The toast only lasts 4 s and automation taps arrive late, so this may be timing; one tap even fell through to the row underneath (`10b`). The code path looks correct, so check it by hand, and consider a longer timeout. |
| 11 | XXXL: rows stack, no mid-word breaks, text capped | **Pass (with 02's issue)** | No mid-word breaks; List rows and summary cards stack cleanly. Long week-card names truncate ("Three-bean c…"). The Tonight stats still run under the clock (same as 02). `11a`–`11c` |
| 12 | Dark mode: Tonight, Browse, Meal page | **Pass** | No regressions apart from the clock overlap on Tonight (02). `12a`–`12c` |

**Also confirmed during the re-check:**
- The list-savings fix (Broken 1) still holds: the bar kept "instead of $2.87" after I browsed the quesadilla page.
- The "saved so far" card now names Oct and Nov 2026.
- Browse search works when typed into after tapping the search button (earlier Rough note retracted).

**Still open:** the status-bar overlap on Tonight (02), no Undo when the last dinner is removed (10), plus the items RECHECK.md already lists (segmented control at large text, the two unlabeled accessibility elements, and the widget on the home screen).

## Re-check 2 (after commits 9c323c7 and 48933ca)

Run on 2 Dec 2026 on the same iPhone 16 Pro simulator (iOS 18.6, locale `en_FR`), fresh install, following round 2 of `ios/verify/RECHECK.md`. Screenshots are in `ios/verify/screens/recheck2/`.

**Build:**
- One compile error: `'@discardableResult' attribute cannot be applied to this declaration` (`AppState.swift:192`). The new `weekToast` property had been inserted between `addToWeek`'s doc comment plus `@discardableResult` and the function itself. Fix: moved both back onto `addToWeek` (commit `5a108d4`).
- After that, app and widget build with **0 errors, 0 warnings**.
- `swift test`: **74 tests, 0 failures**.

| # | Check | Result | Notes |
|---|---|---|---|
| 01 | Espresso band behind the clock, default and AX3 | **Fail** | With the photo title at the top, the clock still draws over "TONIGHT / Egg & edamame…" (`01a`), and at AX3 over the header text (`01b`). Cause: the band is `Color.mimiSurfaceInverse.frame(height: geo.safeAreaInsets.top)` inside a `GeometryReader` that has `.ignoresSafeArea()`. Ignoring the safe area makes `safeAreaInsets.top` 0, so the band has zero height. Reading the inset from a GeometryReader that respects the safe area, or using `.safeAreaInset(edge: .top)`, should fix it. Also at AX3: the Tonight receipt's row labels break mid-word ("CRA/VIN/G", "SWA/P"). |
| 02 | One dinner: × → toast over the empty state for ~6 s → Undo restores | **Fail (half)** | The "Removed Egg & edamame rice bowl · Undo" toast now shows over the empty state ✓ (`02a`). Tapping Undo closed the toast but the dinner did **not** come back; the week stayed empty (`02b`). |
| 03 | Three dinners: remove the middle one, Undo, it returns in the middle | **Fail (intermittent)** | In four Undo taps (each within 1–3 s, well inside the 6 s), the dinner came back once (2 → 3 dinners, in its original place). The other three times the toast closed and nothing came back (`03a`, `03b`). The code path (`removeFromWeek` → `weekBeforeRemoval`, `undoWeekRemoval` restores it) looks right on paper, so something else is clearing or skipping the snapshot. Needs a debugger. |
| 04 | Onboarding step 3: allergy caveat above the tiles, no scrolling | **Pass** | `04-onboarding-step3-caveat.png` |
| 05 | Pasta/feta/butter rows say "Store price · median of N" | **Pass** | Broccoli & white bean pasta in the week list: Dried pasta (median of 70), Feta (14), Parmesan (4), Olive oil (42), Broccoli (3), Soy sauce (66), Green lentils (3). Butter isn't in these meals, but the Prices screen shows it as a store price (49 prices). `05a`, `05b` |
| 06 | List and meal-page footers name "store prices (Open Prices, Dec 2025–Nov 2026)" | **Pass** | List: `06a`. Meal page: `06b`. Tonight's receipt and the "saved so far" card name it too. |
| 07 | About → prices: Open Prices paragraph and credit | **Pass** | "…from Open Prices by Open Food Facts (prices.openfoodfacts.org, ODbL). Each one is the median of at least 3 prices from at least 2 stores…" `07-about-prices-open-prices.png` |
| 08 | Prices screen: "US store median · N prices, Dec 2025–Nov 2026" | **Pass** | Avocado (18 prices), Broccoli (3), Butter (49). Minor: sample rows on this screen say just "Sample price", with no "· Nov 2026" as on the lists. `08-prices-screen-store-median.png` |
| 09 | Search "tex mex" and "high protein" return meals | **Pass** | `09a`, `09b` |
| 10 | List switch is a tomato pill and grows at AX3 | **Pass** | `10a`, `10b`. The empty unlabeled segment from round 1 is gone: the switch is now two labeled buttons. **New at AX3:** list rows break prices mid-number ("$0./25") and truncate quantities ("12…"), so rows don't stack (`10b`). |

**Still open:** 01 (status-bar band height is 0), 02/03 (Undo doesn't reliably restore), the AX3 mid-word and mid-number breaks in the Tonight receipt and list rows, plus the items RECHECK.md already lists (widget on the home screen, the unlabeled button next to More options).
