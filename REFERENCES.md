# Mimi reference library

Checked 9 Dec 2026. Use this when building something Mimi has never had: open the one file named,
write Mimi's own version, and don't add a package (Mimi has no third-party dependencies).

## Licences

| Repo | Licence | Last commit | Code use |
|---|---|---|---|
| [EmergeTools/Pow](https://github.com/EmergeTools/Pow) | MIT | Feb 2026 | Allowed, keep the notice |
| [BigTsung/SwiftUI-Motion-Library](https://github.com/BigTsung/SwiftUI-Motion-Library) | MIT | Nov 2026 | Allowed, keep the notice |
| [SwiftUIX/SwiftUIX](https://github.com/SwiftUIX/SwiftUIX) | MIT | Aug 2026 | Allowed, keep the notice |
| [Shubham0812/SwiftUI-Animations](https://github.com/Shubham0812/SwiftUI-Animations) | Apache-2.0 | Oct 2026 | Allowed, keep the Apache notice |
| [b3ll/Motion](https://github.com/b3ll/Motion) | BSD-2-Clause | Jun 2024 | Allowed, but unmaintained; SwiftUI springs cover it |
| [Dimillian/IceCubesApp](https://github.com/Dimillian/IceCubesApp) | AGPL-3.0 | Oct 2026 | **Study only.** AGPL would force Mimi open source |
| [amosgyamfi/open-swiftui-apps](https://github.com/amosgyamfi/open-swiftui-apps) | None | May 2026 | **Study only.** All rights reserved |
| [amosgyamfi/open-swiftui-animations](https://github.com/amosgyamfi/open-swiftui-animations) | None | Aug 2026 | **Study only.** All rights reserved |

## Motion: Mimi's version and the closest reference

| Mimi | Reference file |
|---|---|
| `Components/ShineOnce.swift` | Pow `Sources/Pow/Effects/ShineEffect.swift` |
| `.pop(trigger:)` (saved heart) | Pow `Sources/Pow/Effects/JumpEffect.swift`, `PingEffect.swift` |
| `Screens/Choice/Rise.swift` | Pow `Sources/Pow/Transitions/Move.swift` |
| `Components/CountingMoney.swift` | BigTsung `Sources/MotionLibrary/Text/CountUpText.swift` |
| `Screens/Cook/Confetti.swift` | BigTsung `Sources/MotionLibrary/Shape/Confetti.swift`; Pow `Sources/Pow/Effects/SprayEffect.swift` |
| `Components/TickBox.swift` | BigTsung `Sources/MotionLibrary/Shape/AnimatedCheckmark.swift`, `DrawOn.swift` |
| `.pressable` | Pow `Sources/Pow/Effects/HapticFeedbackEffect.swift` |
| `Theme/Stretch.swift` | BigTsung `Sources/MotionLibrary/Card/DragToDismiss.swift` |
| `App/MealZoom.swift` | The system zoom transition (iOS 18) |

Not reachable from Claude's sessions: Mobbin (its connector needs a paid plan), Page Flows (blocks
automated requests), Refero (needs an account). For a benchmark app, send screenshots.
