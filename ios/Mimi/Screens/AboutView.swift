import SwiftUI
import MimiCore

/// Where Mimi's numbers come from, what it doesn't claim, and credits. Opened from Settings.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    /// Off when pushed from Settings, where Back is the way out.
    var showsDone = true

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Space.md) {
                    HStack(alignment: .bottom, spacing: Space.md) {
                        TomatoMark(size: 56)
                        Logo(size: 40)
                    }
                    Text("Cheaper versions of the dinners you crave.")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInkMuted)
                    Text(version)
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .padding(.vertical, Space.sm)
                .listRowBackground(Color.clear)
            }

            section("Prices", [
                "Staples like chicken breast, rice, eggs, beans and ground beef use U.S. city average retail prices from the Bureau of Labor Statistics (Average Price Data), for \(USAveragePrices.periodLabel), via FRED at the Federal Reserve Bank of St. Louis.",
                "Many other ingredients, like pasta, feta, salmon, butter and canned tomatoes, use the median of real US shelf prices that people logged at stores between \(StorePrices.periodLabel), from Open Prices by Open Food Facts (prices.openfoodfacts.org, ODbL). Each one is the median of at least 3 prices from at least 2 stores. These prices lean toward the stores and brands that contributors shop at.",
                "Set where you shop and Mimi uses your region’s BLS averages (Northeast, Midwest, South or West) where BLS publishes them, and the median of store prices logged in your region where there are at least 5 from 3 stores. BLS averages are never replaced by logged prices.",
                "Everything else uses sample prices, labeled as such. All prices are estimates, not live prices at your store.",
                "Pack sizes on the list are common US shelf sizes, not a particular store’s. The register estimate prices whole packs at the same price per ounce, so what’s left over is counted too.",
                "Prices you enter stay on this iPhone.",
            ])
            section("Photos", [
                "The food photos are illustrations made with AI to show each dish. Your dinner may look a little different.",
            ])
            section("Nutrition and allergens", [
                "Protein and calories are estimates from standard ingredient values. Mimi doesn’t give medical or dietary advice.",
                "Foods to skip is a preference, not an allergy filter. Check labels for allergens.",
            ])
            Section {
                Text("Testing Mimi with TestFlight? Take a screenshot and tap Share Beta Feedback, or write to us below.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .mimiRow()
                if let url = MimiConfig.feedbackURL(version: version) {
                    Link(destination: url) {
                        Label("Send feedback", systemImage: "envelope")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiAction)
                    }
                    .mimiRow()
                }
            } header: {
                MimiSectionHeader("Feedback")
            }
            section("Privacy", [
                "No account, no ads, no tracking. Your swaps, saved dinners, list, prices and region are stored only on this iPhone. Finding your region with your location asks Apple’s location service for your state once.",
            ])

            Section {
                ForEach(fonts, id: \.file) { font in
                    NavigationLink {
                        LicenseView(title: font.name, file: font.file)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(font.name).mimiText(.body).foregroundStyle(Color.mimiInk)
                            Text("SIL Open Font License 1.1").mimiText(.bodySmall).foregroundStyle(Color.mimiInkMuted)
                        }
                    }
                    .mimiRow()
                }
                Text("Sounds were made for Mimi.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .mimiRow()
            } header: {
                MimiSectionHeader("Credits")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private let fonts: [(name: String, file: String)] = [
        ("Fraunces", "OFL-Fraunces"),
        ("Bricolage Grotesque", "OFL-BricolageGrotesque"),
        ("IBM Plex Mono", "OFL-IBMPlexMono"),
    ]

    private func section(_ title: String, _ lines: [String]) -> some View {
        Section {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .mimiRow()
            }
        } header: {
            MimiSectionHeader(title)
        }
    }
}

/// A bundled license file, shown as plain text.
private struct LicenseView: View {
    let title: String
    let file: String

    var body: some View {
        ScrollView {
            Text(licenseText)
                .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .footnote))
                .foregroundStyle(Color.mimiInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.xl)
                .textSelection(.enabled)
        }
        .background(Color.mimiBg)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var licenseText: String {
        guard
            let url = Bundle.main.url(forResource: file, withExtension: "txt"),
            let text = try? String(contentsOf: url, encoding: .utf8)
        else { return "SIL Open Font License 1.1 — https://openfontlicense.org" }
        return text
    }
}

/// App-wide settings to fill in before release.
enum MimiConfig {
    /// Where "Send feedback" writes to. Empty hides the link; set it to your support address.
    static let feedbackEmail = ""

    static func feedbackURL(version: String) -> URL? {
        guard !feedbackEmail.isEmpty else { return nil }
        let subject = "Mimi feedback (\(version))".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "mailto:\(feedbackEmail)?subject=\(subject)")
    }
}
