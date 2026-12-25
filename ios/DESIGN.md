# Mimi design direction

> **Current model (Dec 2026), which overrides anything below that disagrees:** Mimi no longer
> compares against an "original" dish or shows a saving. Every dish shows one price, **what it
> costs a serving**, with one plain source line (`priceSourceLine`). The list shows one number,
> **the estimated register total** in whole packs, and its rows add up to it. There is one dish page
> (`MealDetailView`), reached from Choice and Browse alike, with one button: **Make my list**.
> The Compare screen, the savings ledger, the saved stamp and the share receipt are gone.
> Mimi is about **meals**, not just dinner: breakfast dishes are picks too. The price is anchored by a
> promise, not a comparison: `PickPromise` (under $5 a serving, at least 20g of protein) filters
> every pick, so the claim stays true with the person's own prices and region.
> Picks are meals, not swaps: `pickableMeals` is every allowed meal that keeps the promise, ordered
> by the person's goal; `dailyRotation` takes the cravings in turn and `todaysPick` walks it one
> day at a time (Choice, widget and reminder agree). Browse shows the same meals, by craving.

Mimi is not a recipe app. It makes one decision every evening: *"you're craving X; here's the smarter version."*
Every screen should feel like that decision is one gesture away. Generic recipe apps (HelloFresh, Yazio,
Pinterest) are grids of cards, rows of buttons and four or five tabs. Mimi should not look or move like them.

## What's wrong today (from the code)

1. **Tonight asks too much.** Five actions compete: Swap it, Keep original, Another swap, Share, See the full comparison.
2. **Choosing a swap teleports you.** `AppState.choose` sets `selectedTab = .list`, so the screen jumps to another tab and you lose context.
3. **Four tabs, like every recipe app.** Saved is a thin tab of its own.
4. **Browse is a generic grid.** It doesn't tell Mimi's story: within a craving, the same dinner at several prices.
5. **Light-only colors.** Dark mode has never been designed or checked.
6. **37 of 55 meals use placeholder cards.** They need to look intentional (typographic, color-coded by craving), not unfinished.

## Status

Built (needs a simulator pass): 1 swipeable receipt, 2 receipt prints in, 3 three tabs with the list as a sheet,
4 browse by craving, 5 list progress bar, 6 menu-card placeholders, 7 dark mode (adaptive tokens; Tonight,
onboarding, receipts and the share image stay fixed), swipe-to-check rows and the "List done" stamp. Every item
is built; all of it still needs a simulator pass.

## The redesign, in priority order

### 1. Tonight is a swipeable receipt
- The receipt card is the whole screen. **Swipe right** (or tap "Swap it") commits the swap. **Swipe left** shows the next swap. **Tap** opens the full comparison.
- While dragging, the card follows the finger with a slight rotation, then springs back or flies off.
- Committing tears the receipt off and slides the **grocery list up as a sheet** (medium and large detents) over Tonight. No tab jump.
- Keep original and Share move into a `…` menu on the card.
- Accessibility: `accessibilityAction`s for "Swap it", "Next swap" and "Compare". Buttons stay visible when Reduce Motion or VoiceOver is on.

### 2. The receipt prints
- On first appear, the receipt feeds down from a slot at the top, its line items appear with a small stagger (about 40 ms), and the savings figure counts up (`contentTransition(.numericText())`).
- With Reduce Motion on, it simply fades in.

### 3. Three tabs: Tonight, Browse, List
- Saved becomes a "Saved" filter chip at the top of Browse.

### 4. Browse by craving
- Sections such as "Craving pasta night?", each a horizontal row ordered from the priciest meal to the smartest swap, with a thin price ladder (e.g. `$4.10 → $3.04 → $1.68`).
- Search stays at the top. Goal and skip preferences still filter.

### 5. The grocery list in the store
- Header: a progress bar plus "4 of 9 · $3.12 left".
- Rows: larger tap targets, swipe to check. Checked rows already sink to the bottom of their aisle with a haptic.
- When everything is checked, the list shows a small "Done" stamp in the receipt style. No confetti.
- **On the Lock Screen** (Live Activity, `ShoppingTrip`): it starts when the first item is ticked off,
  which is when you're in the store. It shows "4 of 9 left", the next item in aisle order, and a tomato
  **Got it** that ticks that item off without unlocking. It has no prices; the list has them, with
  their source. When everything's bought it says "All bought. Time to cook." and clears after 15
  minutes. It ends at once if the dinner changes or every tick is undone. The Dynamic Island shows
  the tomato and "4 left". To review every state, launch with `-mimiActivity YES`.
- **Siri and Shortcuts** (`MimiShortcuts`): "What’s today’s pick in mimi" says the dish and its price
  a serving, "estimated for <month>". "Make my list in mimi" puts today’s pick on the list, unless a
  dinner is already there, and says "<dish> is on your list" without opening the app. Not "Make my
  mimi list": Siri hears that as a Reminders list. Siri wouldn't run an intent that opens the app by
  voice ("Sorry, I can't help with that"), so Open my list is in Control Center and Shortcuts only.
  iOS 27 Siri answers a spoken "Make my list in mimi" the same way (it treats it as its own list
  request), so the card under today's pick has one tomato **Make my list** button that runs
  `MakeListIntent` without opening the app, and says "On your list" once it's there.
- **Control Center** (`ListControl`): "Open my list" for Control Center, the Lock Screen and the
  Action button, so the list is one tap away in the store. It runs `OpenListIntent`, which the app and
  the widget share (`MimiWidget/ListControl.swift`).
- **Widgets**: the medium widget carries the screen's one action, a tomato **Make my list**
  (`mimi://make-list`), run by the same routine as Siri's (`MakeListIntent.makeTodaysList`), so it
  opens the list it already has instead of replacing it. On a tinted Home Screen the photos stay
  photos, desaturated in the tint (`widgetAccentedRenderingMode`), and the meal name takes the accent.
- **App icon**: the tomato on cream, plus iOS 18's dark variant (the tomato on transparent, iOS adds
  the dark backdrop) and tinted variant (grayscale, leaves darker than the body, on black).

### 6. Placeholder cards that look designed
- Use the meal's name set large in the serif on the craving's color, with a subtle paper texture. They should look like a menu card, not a missing image.

### 7. Dark mode
- Add dark values for every color token in `Theme.swift`, and check every screen in dark mode.

## Motion and feel rules
- Springs: `.snappy` for state changes, `.bouncy` only for small successes. Nothing longer than about 350 ms.
- Haptics: `.selection` for toggles (check, save, next), `.success` for commits (swap). Already wired in a few places.
- Numbers never jump: prices and savings use `contentTransition(.numericText())`.
- Data is local, so there are no spinners. Screens keep their content while reloading.
- Respect Reduce Motion and the largest Dynamic Type size.

## Rules that never change
- Every price shows its source and date ("US avg (BLS, Oct 2026) + sample prices").
- No allergen, diet or health claims. Show "Check labels for allergens."
- The grocery list is never paywalled.

## How to check each item is done
Build and run in the simulator. For each item, take screenshots in light mode, dark mode and the largest text size, and
tap through the flow with UI automation. Run `swift test` in `ios/MimiCore` before committing.

## Appetite, color and feel (warm kitchen)

Why the palette is warm:
- **Warm colors raise appetite.** Red, orange and yolk yellow are the food-industry standard. Blue and purple suppress appetite, and deep cool green reads as "healthy", not "delicious".
- **Tomato `#C8381F` is for actions:** primary buttons, selected chips, links, the logo and the icon.
- **Yolk `#F7B538` is the one thing to tap** on dark screens (Swap it), and stays scarce so it keeps its pull.
- **Espresso `#1F1511` is for night screens.** Warm darks make food photos glow, the way restaurant lighting does. Cool darks make food look cold.
- **Butter `#FFF6EA` / paper `#FFFCF5` are the pages and the receipt.**
- **Basil `#2B7340` has one meaning: better.** It marks protein kept, Mimi's pick and money saved. Never use it for actions.
- **Every text pair meets WCAG AA** (≥ 4.5:1) in light and dark.

**Food first.** Tonight leads with a big photo of the swap, with the original as a small faded "instead of".

**Feel**
- **Buttons squish:** a 0.96 spring on press (`pressable`), with no squish under Reduce Motion.
- **Haptics only at moments that matter:** check, save, next step, a committed swap, list done.
- **Sounds are short and quiet:** print (swap), stamp (list done, recipe finished), tick (check), pop (save). They use the ambient audio session, so they respect the silent switch and mix with music. There's an on/off toggle in Tonight's … menu.

## Brand marks
- **Wordmark:** "mimi" in soft, chunky Fraunces Black; tomato-red i-dots, with one small basil leaf on the last i (`Logo`, vector shapes in `WordmarkShapes.swift`). The letters are espresso on light and cream on dark; the dots are always tomato.
- **Tomato:** the app icon, and `TomatoMark` in the app. It appears only at the app's own moments: the setup welcome, loading (`TomatoLoader` breathes), empty states, errors (tipped over) and the end of a recipe. Don't scatter it as decoration.
- **Food first, everywhere:** Tonight leads with a big swap photo, and the meal page has a 380pt hero with the name set over it. Browse cards have taller photos and two-line serif titles.

## Signature motion
- **Receipt prints:** on Tonight, each new receipt feeds out from the top over about 0.55s (`ReceiptCard(prints: true)`). It's instant with Reduce Motion, and the shared image is always the full receipt.
- **Card zoom:** a Browse card zooms into its meal page (`MealZoomSource` / `MealZoomDestination`).
- **Ticks land, then sink:** a ticked item stays put while the tick lands, then slides to the bottom of its aisle about 0.45s later, so quick ticks settle together. It sinks at once with Reduce Motion.
- **Browse rows breathe:** cards ease in from a row's edges as it scrolls (0.93 scale, 0.7 opacity at the edge). They stay still with Reduce Motion.
- **Setup skip tiles:** big food tiles (emoji, name, "ON THE MENU" / "SKIPPING"). Skipping fades the tile, strikes the name through in yolk and gives a selection tick.

## Borrowed from the best food apps (and made Mimi's)
Studied real screens of Burger King, Uber Eats, Bene Bono and Frichti (Pablooo library), plus DoorDash's well-known patterns.
- **Type: two faces.** The system sans (SF Pro) sets everything you read to use the app: labels, body, buttons and every number, prices included, with even-width digits. The serif sets dish names and headings, the menu voice: Lyon Text when a licensed copy is bundled (add the files to `Resources/Fonts` and `UIAppFonts`; `MimiFont` finds it by name), otherwise Georgia, which ships with iOS. Lyon Text is a commercial face and is not in the repo. The wordmark stays drawn from Fraunces (OFL).
- **Tomato has one job:** the main action on each screen (Make my list, Start cooking, Get started). System controls, the selected tab, ticks, progress and the list bar are ink or espresso.
- **Icons: Phosphor, one family (MIT, phosphoricons.com).** Vector templates in the asset catalog, tinted in code like symbols. Tabs use the regular weight when idle and fill when selected; icons beside text use bold, and a chosen state (saved heart) uses fill. The Pick tab is Mimi's own tomato, drawn on Phosphor's 256 grid at its 16-unit stroke so it sits with the others. About shows the MIT licence text (`Resources/Licenses/MIT-Phosphor.txt`). Apple's symbols stay for universal controls (back, close, share, search, checkmarks). Food art (cravings, pantry) stays Mimi's own drawings.
- **Empty-state drawings: one set of four.** `empty-list` (a kraft bag with only a receipt), `empty-plate` (a bare plate, fork, knife and one tomato), `empty-search` (a magnifier over an empty bowl), `empty-saved` (an empty recipe box under an outlined heart). Flat shapes with thick espresso outlines in the brand's kraft, cream, tomato and mustard, made with Figma's AI vector illustration in the "Mimi empty states" Figma file, so they're Mimi's own art with no licence strings, and About says they were made with AI. They're opaque art on a transparent background and read on cream and espresso alike, so there's no dark variant. Renders came off a grey canvas; `ios/verify/matte.py` removes it, un-blending the anti-aliased edge so there's no grey halo, and writes the @2x/@3x PNGs. A new empty state gets a fifth drawing in the same prompt style, not a different look.
- **Craving shortcuts** (DoorDash's cuisine row): round photos at the top of Browse jump to each craving row.
- **Badges** (DoorDash's "Most loved"): "SMART PICK" in yolk on meals that are another meal's cheaper swap for your goal.
- **Cart bar** (Burger King's "My cart", Bene Bono's struck-through total): a tomato `ListBar` on Browse showing your list, items left and $new ~~$old~~. Tap to open the list.

## Pantry ("I already have this")
- **Swipe a list row left** for "At home". It moves to a dashed "Already at home" section, where tapping puts it back and "Always" adds it to the pantry.
- **Your pantry** (Tonight's … menu, or the prompt card on a list): tiles for 19 common staples. Pantry items are left off every list.
- **Totals:** lists show "To buy tonight / this week" next to what's already at home. Meal prices and swap comparisons never change, so they stay honest.
- **Suggestions:** cards show "4/6 at home". A swap that uses more of your pantry wins close calls (within 25¢, 5% protein or 5 minutes). "From my kitchen" in Browse shows meals that are at least half at home.
