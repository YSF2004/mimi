#if DEBUG
import SwiftUI
import WidgetKit
import MimiCore

/// Every widget size, drawn in the app for design reviews (-mimiWidgets YES). It approximates the
/// home screen and lock screen around the widget: the real system adds the margins and the
/// container background, so this does the same by hand. Debug builds only.
struct WidgetGallery: View {
    @Environment(AppState.self) private var appState

    private var entry: TonightEntry {
        let pair = appState.pick(on: .now)
        let comparison = pair.map { compareMeals($0.original, $0.swap) }
        return TonightEntry(
            date: .now,
            original: pair?.original,
            swap: pair?.swap,
            savedCents: comparison?.priceSavingsCents ?? 0,
            savedPct: comparison?.priceSavingsPct ?? 0,
            proteinKeptPct: comparison?.proteinRetainedPct ?? 0,
            savedThisMonthCents: appState.monthReceiptNow().totalSavedCents
        )
    }

    var body: some View {
        let entry = entry
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                label("Home screen")
                HStack(spacing: 22) {
                    TonightWidgetView(entry: entry, familyOverride: .systemSmall)
                        .padding(16)
                        .frame(width: 170, height: 170)
                        .background(TonightWidgetView.smallBackground(entry))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Color.clear.frame(width: 170, height: 170)
                }
                TonightWidgetView(entry: entry, familyOverride: .systemMedium)
                    .padding(16)
                    .frame(width: 364, height: 170)
                    .background(Color.mimiSurfaceInverse)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                label("Lock screen")
                TonightWidgetView(entry: entry, familyOverride: .accessoryInline)
                    .foregroundStyle(.white)
                TonightWidgetView(entry: entry, familyOverride: .accessoryRectangular)
                    .foregroundStyle(.white)
                    .frame(width: 172, height: 76, alignment: .leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // A plain wallpaper stand-in, so the widgets are judged on something other than Mimi's own background.
        .background(LinearGradient(colors: [Color(red: 0.25, green: 0.33, blue: 0.45), Color(red: 0.12, green: 0.14, blue: 0.2)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.7))
    }
}
#endif
