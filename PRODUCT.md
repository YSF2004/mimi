# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Budget-minded home cooks in the United States deciding what to make for dinner, most nights. They cook for one or two, have a dinner in mind they're craving, and want to spend less without giving up that kind of meal or its protein. The phone is with them in the kitchen and at the store, often held in one hand.

## Product Purpose

Mimi suggests a cheaper dinner of the same kind as the one you crave (a burger for a burger, a curry for a curry) that keeps at least 70% of the protein, shows the numbers, writes the grocery list and walks you through cooking it. Success is a person swapping their dinner, cooking the swap, and seeing what they saved.

## Positioning

The swap is matched to the craving, not to a diet: same kind of dinner, cheaper, with the protein kept and the math shown. Every price is labelled with its source and date, so the savings are honest estimates rather than claims.

## Operating Context

- Tonight: a full-screen, swipe-up feed of swaps, one dish per screen, starting on the day's pick (the same one the home-screen widget shows). "For you" reorders by what the person saves, swaps, cooks and skips, on the device only.
- Browse: meals by craving; meal pages with numbered steps.
- List: tonight's grocery list by aisle, this week's plan, and the pantry (things always at home are left off lists).
- Cook mode: one step at a time, tap-to-start timers, screen stays awake.
- Used one-handed, often with busy hands, in kitchens and stores.

## Capabilities and Constraints

- Native SwiftUI app for iPhone, iOS 18+, plus a WidgetKit widget and a Live Activity for shopping. No account, no server; everything stays on the device.
- 80 meals in 12 cravings. Prices in US dollars: BLS U.S. city averages, medians of real U.S. shelf prices from Open Prices (Open Food Facts), and labelled sample prices; people can enter their own prices.
- Honesty rules from the original brief, binding:
  - Every price shows a small source and date label. Sample prices are never presented as live.
  - No claims about allergens, dietary suitability or health outcomes; show "Check labels for allergens."
  - The grocery list is never paywalled.
- Meal photos: AI-generated illustrations (Figma) are accepted and labelled "Illustrative photo"; the person's own photos can replace them through `ios/tools/add_photos.py`.
- Open decision: whether and how to expand beyond the US market.

## Brand Commitments

- Name: mimi (lowercase wordmark with a tomato i-dot and one basil leaf).
- Palette: tomato red, espresso dark, yolk yellow and basil green on cream. Binding.
- Iconography: Mimi's own tomato-world icons (cloche, steaming bowl and receipt tab icons; pantry jar, week calendar, pan, takeout box, heart, price tag, timer, flame) in place of SF Symbols for Mimi's own concepts. Binding. Universal controls (back, close, share, search, checkmarks) stay SF Symbols.
- Typography is not binding: Fraunces Soft Black (display), Bricolage Grotesque (body) and IBM Plex Mono (numbers) are current choices, open to change.
- Voice: plain and factual, no slogans or sales language.

## Evidence on Hand

- Real price data: `ios/MimiCore/Sources/MimiCore/USAveragePrices.swift` (BLS via FRED), `StorePrices.swift` (Open Prices medians, with price and store counts).
- Meal photos: `ios/Mimi/Resources/Assets.xcassets/photo-*` (AI illustrations; 21 portrait feed photos, 59 older square ones).
- Simulator screenshots: `ios/verify/screens/`.
- No users, testimonials, reviews or usage data yet. Do not invent any.

## Product Principles

1. The craving comes first: a swap is only offered within the same kind of dinner.
2. Show the math, honestly: every number is traceable to a labelled source and date.
3. The saving is the reward: make the money saved the clearest thing on screen.
4. Hands are busy: one-handed, glanceable, forgiving.
5. Nothing leaves the phone.

## Accessibility & Inclusion

Dynamic Type up to accessibility sizes, VoiceOver labels and actions on every control, Reduce Motion honored by every animation, Dark Mode as a first-class appearance.
