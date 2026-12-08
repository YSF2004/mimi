import UIKit

// App target only: the widget shares Theme.swift but can't reach UIApplication.
extension MimiAppearance {
    /// The tab bar in the page's colors: espresso under Choice's dark, full-screen food, so the page
    /// runs to the bottom edge; the usual cream everywhere else. Same fonts and tomato selection.
    @MainActor
    static func setTabBar(dark: Bool) {
        let tabs = dark
            ? tabBar(background: UIColor(hex: 0x1F1511), line: UIColor(hex: 0x382A23),
                     muted: UIColor(hex: 0xC2AC9E), selected: UIColor(hex: 0xFF7A5C))
            : tabBar(background: dynamic(0xFFFDF8, 0x201713), line: dynamic(0xEFDFCC, 0x382A23),
                     muted: dynamic(0x7B655A, 0xC2AC9E), selected: dynamic(0xC8381F, 0xFF7A5C))
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows {
                for bar in tabBars(in: window) {
                    bar.standardAppearance = tabs
                    bar.scrollEdgeAppearance = tabs
                }
            }
        }
    }

    private static func tabBars(in view: UIView) -> [UITabBar] {
        if let bar = view as? UITabBar { return [bar] }
        return view.subviews.flatMap(tabBars(in:))
    }
}
