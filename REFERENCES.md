# Mimi reference library

What we study before building a screen, a component or a motion in the iOS app, and what we found,
so the same research isn't done twice. The goal is never to copy a product: it's to borrow proven
design and engineering, then make it Mimi's (tomato and espresso, Lyon/Georgia serif and the system
sans, Icons8 Puffy controls, the rules in `ios/DESIGN.md`).

Last verified: **9 Dec 2026**. The original list came from a ChatGPT search, so every entry below
was checked by hand. If a status changes, update it here.

## How we use it

1. Before a substantial feature, read the matching section below. Open the specific file or page
   named, not the whole repository.
2. Prefer something that shows both the behaviour and working code.
3. Check the licence column before anything leaves a repo. **Study only** means read it to understand
   the technique, then write our own: no code, assets or text copied.
4. Don't add a dependency when a small native implementation does the job. Mimi has no third-party
   packages today, and every effect in the motion table already exists in our own code.
5. Never say a reference was inspected when it wasn't (paywalled, blocked, or the app isn't
   installed). Ask the owner for screenshots instead.
6. Verify in the real app: `ios/verify/shoot.sh` on the Mac (screenshots, UI tests, accessibility
   audit), then shut the simulator down with `ios/verify/shoot.sh done`.
7. Add what you learn to the findings log at the bottom.

## Access from Claude's sessions

| Source | Status | Notes |
|---|---|---|
| Mobbin MCP | **Blocked** | Returns "Mobbin MCP requires a paid plan." The website loads, but screens need an account. |
| Pablooo MCP | Works, free | Real food and grocery apps: Yazio, HelloFresh, Bene Bono, Frichti, Burger King, Pinterest recipes, Metric, Bevel, Apple Health. None of the seven benchmark apps below came up. Any answer that uses it must end with "Benchmark powered by Pablooo.club for free". |
| Page Flows | **Blocked** | Answers 403 to automated requests. |
| Refero | Loads | The library is mostly behind an account; not inspected. |
| Figma MCP | Works, limited | Starter plan: a small daily tool-call limit, and AI generation spends Figma credits. The empty-state drawings came from here. |
| XcodeBuildMCP | Build tools only | It runs in the cloud container (Linux), so UI snapshot and tap fail. Use `ios/verify/shoot.sh` on the Mac instead. |
| GitHub repos | Read by git | The GitHub API is off for repos outside the project, but public repos clone over git (`git clone --depth 1 --filter=blob:none --no-checkout`, then check out single files). Keep clones in the scratchpad, never in the repo. |

## 1. UI and UX design

| Reference | Status | Use it for |
|---|---|---|
| [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/) | Free | The rules we follow. Pages that map to Mimi: [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) (3 tabs), [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) (list, Settings, price sources), [Lists and tables](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables) (the grocery list, swipes), [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) (Dynamic Type), [Dark mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode), [Color](https://developer.apple.com/design/human-interface-guidelines/color), [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility), [Motion](https://developer.apple.com/design/human-interface-guidelines/motion), [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), [Loading](https://developer.apple.com/design/human-interface-guidelines/loading), [Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback), [Searching](https://developer.apple.com/design/human-interface-guidelines/searching), [Collections](https://developer.apple.com/design/human-interface-guidelines/collections), [Charts](https://developer.apple.com/design/human-interface-guidelines/charts), [Layout](https://developer.apple.com/design/human-interface-guidelines/layout). |
| [Apple Design Resources](https://developer.apple.com/design/resources/) | Free | iOS UI kits and SF Symbols for mock-ups. |
| [Mobbin](https://mobbin.com/) | Paid | Real iOS screens and flows. Blocked for Claude (see above). |
| [Refero](https://refero.design/) | Mostly paid | Visual references. Not inspected. |
| [Page Flows](https://pageflows.com/) | Paid, bot-blocked | Recorded journeys. Not inspected. |

## 2. Source code and implementation

| Reference | Licence | Last commit | Use it for |
|---|---|---|---|
| [Apple sample code](https://developer.apple.com/documentation/samplecode/) (the old `/sample-code/` link redirects here) | Apple's sample code licence; check the LICENSE file in each sample | — | First stop for any system API: widgets, App Intents, StoreKit, accessibility. |
| [SwiftUI Field Guide](https://www.swiftuifieldguide.com/) | Free to read | — | How layout actually resolves: [safe area](https://www.swiftuifieldguide.com/layout/safe-area/) (the dish hero and button bar), [flexible frames](https://www.swiftuifieldguide.com/layout/flexible-frames/), [ideal size](https://www.swiftuifieldguide.com/layout/ideal-size/), [Dynamic Type](https://www.swiftuifieldguide.com/layout/dynamic-type/), [alignment](https://www.swiftuifieldguide.com/layout/alignment/), [overlay](https://www.swiftuifieldguide.com/layout/overlay/), [background](https://www.swiftuifieldguide.com/layout/background/), [ScrollView](https://www.swiftuifieldguide.com/layout/scrollview/), [LazyVGrid](https://www.swiftuifieldguide.com/layout/lazyvgrid/), [Layout protocol](https://www.swiftuifieldguide.com/layout/layout/), [debugging](https://www.swiftuifieldguide.com/layout/debugging/). |
| [opensourceios.dev](https://opensourceios.dev/) | Per app | — | Finding open-source apps by category. It lists a Health category (nutrition and other trackers); check each app's licence. |
| [SwiftUIX](https://github.com/SwiftUIX/SwiftUIX) | MIT | Aug 2026 | Hundreds of SwiftUI extensions (`Sources/SwiftUIX/Intramodular/<topic>`). Read one file when a system gap needs filling; don't add the package. |
| [IceCubesApp](https://github.com/Dimillian/IceCubesApp) | **AGPL-3.0: study only** | Oct 2026 | Production SwiftUI architecture: router and environment, packages per feature, lists. Its code can't go into Mimi (AGPL would force the app open source). Mimi's `Router` already follows the same idea. |
| [open-swiftui-apps](https://github.com/amosgyamfi/open-swiftui-apps) | **No licence: study only** | May 2026 | Small complete app examples. With no licence, all rights are reserved. |

## 3. Animation, motion and interaction

Mimi already has its own motion system (`Motion` tokens in `Theme/Theme.swift`). Check this table
before building an effect: compare with ours, borrow the technique, don't add the package.

| Mimi's version | Closest reference file |
|---|---|
| `Components/ShineOnce.swift` (one glint on the list total) | Pow `Sources/Pow/Effects/ShineEffect.swift` |
| `.pop(trigger:)` on the saved heart | Pow `Sources/Pow/Effects/JumpEffect.swift`, `PingEffect.swift` |
| `Screens/Choice/Rise.swift` (pick text rises in) | Pow `Sources/Pow/Transitions/Move.swift`; BigTsung `BlurInText.swift` |
| `Components/CountingMoney.swift` (total counts up) | BigTsung `Sources/MotionLibrary/Text/CountUpText.swift` |
| `Screens/Cook/Confetti.swift` (end of a recipe) | BigTsung `Sources/MotionLibrary/Shape/Confetti.swift`; Pow `Sources/Pow/Effects/SprayEffect.swift`, `Infrastructure/ParticleLayer.swift` |
| `Components/TickBox.swift` (list tick) | BigTsung `Sources/MotionLibrary/Shape/AnimatedCheckmark.swift`, `DrawOn.swift` |
| `.pressable` (calculator press) | Pow `Sources/Pow/Effects/HapticFeedbackEffect.swift`; BigTsung `Sources/MotionLibrary/Support/Haptics.swift` |
| `Theme/Stretch.swift` (stretchy dish header) | BigTsung `Sources/MotionLibrary/Card/DragToDismiss.swift`, `ExpandableCard.swift` |
| `App/MealZoom.swift` (card zooms into the dish) | The system zoom transition (iOS 18); Apple sample code |

| Reference | Licence | Last commit | Notes |
|---|---|---|---|
| [Pow](https://github.com/EmergeTools/Pow) | MIT | Feb 2026 | Change effects in `Sources/Pow/Effects/`, transitions in `Sources/Pow/Transitions/`, a demo per effect in `Example/Pow Example/Examples/`. The best-documented of these. |
| [SwiftUI-Motion-Library](https://github.com/BigTsung/SwiftUI-Motion-Library) | MIT | Nov 2026 | Large and active: `Sources/MotionLibrary/{Card,Shape,Text,Support}`. Many effects are showy (glitch, CRT); Mimi wants the quiet ones. |
| [SwiftUI-Animations](https://github.com/Shubham0812/SwiftUI-Animations) | Apache-2.0 | Oct 2026 | One folder per animation (loaders, `Like`, `Cart`, `DownloadButton`). If code is adapted, keep the Apache notice. |
| [open-swiftui-animations](https://github.com/amosgyamfi/open-swiftui-animations) | **No licence: study only** | Aug 2026 | Good small studies of timing: `EaseIn/EaseOut/LinearAndEased`, `StackedSpring`, `JumpAndFallWithKeyframes`, `JumpAndFallWithPhase`, `PulsingHearts`, `AnimationCompletionCriteria`. Read, don't copy. |
| [Motion (b3ll)](https://github.com/b3ll/Motion) | BSD-2-Clause | **Jun 2024** | Physics springs. Not updated in over two years; SwiftUI's own springs cover what Mimi needs. |

## 4. Design craft (principles, not code)

| Reference | Status | What to take |
|---|---|---|
| [rauno.me](https://rauno.me/) | Loads | Interaction detail: what happens on press, release and interrupt. |
| [emilkowal.ski](https://emilkowal.ski/) | Loads | Motion principles: short durations, motion only with a purpose, interruptible animations. |
| [benji.org](https://benji.org/) | Loads | Visual polish. |
| [joshpuckett.me](https://joshpuckett.me/) | Loads | Product and interface craft. |

These are web sites; translate the principle into SwiftUI, never the web implementation.

## 5. Quality benchmarks

Things 3 (simplicity, type, consistency), Flighty (information hierarchy, data display), Gentler
Streak (personality, kindness), Mercury (premium look), FoodNoms (nutrition presentation), Airbnb
(search and discovery), Apple Journal (native transitions).

**None of these has been inspected by Claude.** They aren't installed in the simulator, Mobbin is
blocked, and Pablooo doesn't seem to have them. To use one as a benchmark, send screenshots or a
screen recording of the moment in question; findings go in the log below.

## 6. Visual verification

- Mac: `ios/verify/shoot.sh build`, then `SHOT_WAIT=4 ios/verify/shoot.sh <name> [launch args]` for
  screenshots (args are listed at the top of the script). `ios/verify/shoot.sh uitest FlowTests` runs
  the flow tests, and `ios/verify/shoot.sh audit` runs Apple's accessibility audit as well.
- Screens the launch args can't reach: add a flow test that calls `saveShot(app, "<name>")`; the
  image lands in `ios/verify/shots/`.
- Always finish with `ios/verify/shoot.sh done`.

## Findings log

Add one dated line per finding: what was studied, what we took, where it went in Mimi.

- 2026-12-09: Library verified. All nine GitHub repos exist. IceCubesApp is AGPL and the two
  amosgyamfi repos have no licence, so all three are study-only. b3ll/Motion has been quiet since
  June 2024. Mobbin's MCP needs a paid plan; Page Flows blocks automated requests.
- Earlier: Burger King, Uber Eats, Bene Bono and Frichti screens (Pablooo) shaped Browse's craving
  row, the floating list bar and the "Smart pick" badge (see `ios/DESIGN.md`, "Borrowed from the best
  food apps").
