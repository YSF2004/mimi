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
                    Text(PickPromise.sentence)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInkMuted)
                    Text(version)
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .padding(.vertical, Space.sm)
                .listRowBackground(Color.clear)
            }

            section("Prices", PriceSources.lines)
            section("Photos and drawings", [
                "The food photos are illustrations made with AI to show each dish. Your meal may look a little different.",
                "The drawings on empty screens were made with AI for Mimi.",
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
                "No account, no ads, no tracking. Your picks, saved meals, list, prices and region are stored only on this iPhone. Finding your region with your location asks Apple’s location service for your state once.",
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
                // Required by the free Icons8 licence: one visible, tappable link to icons8.com.
                Link(destination: URL(string: "https://icons8.com")!) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Icons by Icons8").mimiText(.body).foregroundStyle(Color.mimiInk)
                        Text("icons8.com").mimiText(.bodySmall).foregroundStyle(Color.mimiInkMuted)
                    }
                }
                .mimiRow()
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

    /// The wordmark's letters are drawn from Fraunces. Text is set in the system face and Georgia,
    /// which ship with iOS (or Lyon Text, when a licensed copy is bundled).
    private let fonts: [(name: String, file: String)] = [
        ("Fraunces (the wordmark)", "OFL-Fraunces"),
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
