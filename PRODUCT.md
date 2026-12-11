# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Budget-minded home cooks in the United States who don't want to decide what's for dinner every night. They cook for one or two, want a real meal with enough protein, and want to know what it will cost before they shop. The phone is with them in the kitchen and at the store, often held in one hand.

## Product Purpose

Mimi picks one good dinner a day. Every pick is under $5 a serving at estimated prices, with at least 20g of protein (`PickPromise` in MimiCore, enforced with the person's own prices and region). One tap makes the grocery list by aisle, and cook mode walks through it one step at a time. Success is a person cooking today's pick and coming back for tomorrow's.

## Positioning

The decision is made for you, and the numbers are honest. Mimi doesn't offer a feed of options or a meal plan to manage: it offers today's dinner, what it costs and what to buy. Every price is labelled with its source and date, so the cost is an honest estimate, not a claim.

## Operating Context

- **Pick:** today's dinner, full screen, with its cost per serving and one short source line. The same pick appears on the widgets. Swiping shows another meal; picks learn from what the person chooses and skips, on the device only.
- **Dish:** photo, cost, protein, ingredients and steps, with a servings control.
- **List:** today's grocery list by aisle with an estimated checkout total. Things always at home are left off.
- **Cook:** one step at a time, tap-to-start timers, screen stays awake.
- **Browse:** every meal, by craving.
- **Outside the app:** Home Screen and Lock Screen widgets (the medium one can make the list), a shopping Live Activity on the Lock Screen and in the Dynamic Island, a Control Center control that opens the list, Siri and Shortcuts ("What's today's pick in Mimi", "Make my list in Mimi", answered without opening the app), and an optional 5pm reminder.
- Used one-handed, often with busy hands, in kitchens and stores.

## Capabilities and Constraints

- Native SwiftUI app for iPhone, iOS 18+, with a WidgetKit extension. No account, no server; everything stays on the device. Widgets share data with the app through an App Group.
- 80 meals in 12 cravings. Prices in US dollars from three labelled sources: BLS U.S. city averages, medians of real shelf prices from Open Prices (Open Food Facts), and sample prices where real data is too thin. People can enter their own prices and choose their region. `PriceCoverageTests` reports coverage and fails if the bundled data gets more than 4 months old or sample prices grow.
- Honesty rules from the original brief, binding:
  - Every price shows a small source and date label. Sample prices are never presented as live.
  - No claims about allergens, dietary suitability or health outcomes; show "Check labels for allergens."
  - The grocery list is never paywalled.
- Meal photos: AI-generated illustrations are accepted and labelled "Illustrative photo"; the person's own photos can replace them.
- Distribution: no paid Apple Developer account yet. Builds run on the simulator and, with a free Personal Team, on the developer's own iPhone for 7 days. TestFlight and the App Store wait for a paid account.
- Open decision: whether and how to expand beyond the US market.

## Brand Commitments

- Name: mimi (lowercase wordmark with tomato i-dots and one basil leaf).
- Palette: tomato red, espresso dark, yolk yellow and basil green on cream. Binding. Tomato is reserved for the one main action on each screen.
- Iconography: Phosphor Icons (MIT), regular and bold, with the fill weight for selected tabs; Mimi's own tomato for the Pick tab. Universal controls (back, close, share, search, checkmarks) stay SF Symbols. Binding.
- Typography is not binding: SF Pro for everything you read and every number, a serif for dish names and headings (Lyon Text when licensed, otherwise Georgia), and the wordmark drawn from Fraunces. See `ios/DESIGN.md`.
- Voice: plain and factual, no slogans or sales language.

## Evidence on Hand

- Real price data: `ios/MimiCore/Sources/MimiCore/USAveragePrices.swift` (BLS via FRED), `StorePrices.swift` (Open Prices medians, with price and store counts). Refresh with `ios/tools/fetch_us_prices.py` and `ios/tools/fetch_store_prices.py`.
- Meal photos: `ios/Mimi/Resources/Assets.xcassets/photo-*` (80, AI illustrations).
- Screenshots: `ios/verify/screens/` (simulator) and `ios/AppStore/screenshots/` (App Store, 6.9-inch).
- Store listing, privacy policy and support page: `ios/AppStore/`.
- No users, testimonials, reviews or usage data yet. Do not invent any.

## Product Principles

1. One decision, made well: one pick a day, and the promise always holds.
2. Show the math, honestly: every number is traceable to a labelled source and date.
3. Simple on screen, alive in motion: one number per screen, and motion that explains what changed.
4. Hands are busy: one-handed, glanceable, forgiving.
5. Nothing leaves the phone.

## Accessibility & Inclusion

Dynamic Type up to accessibility sizes, VoiceOver labels and actions on every control, Voice Control names for changing labels, Reduce Motion honored by every animation, Dark Mode as a first-class appearance.
