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
