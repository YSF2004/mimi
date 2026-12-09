import SwiftUI
import MimiCore

/// Where the person shops, so each price comes from the closest good data: their region's BLS
/// average, or real store prices logged in their region, before the U.S. average.
struct RegionView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    /// Off when pushed from Settings, where Back is the way out.
    var showsDone = true
    @State private var locating = false
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                Text("Prices change from place to place. Pick your region and Mimi uses its BLS averages, and real store prices logged there when there are enough. Everything else stays a US average.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.clear)
            }

            Section {
                Button {
                    Task { await locate() }
                } label: {
                    HStack {
                        Label("Use my location", systemImage: "location.fill")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiAction)
                        Spacer()
                        if locating { ProgressView() }
                    }
                }
                .disabled(locating)
                .mimiRow()
                if let problem {
                    Text(problem)
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .mimiRow()
                }
            } footer: {
                Text("Uses your approximate location once to find your state. Only the region is kept, on this iPhone.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
            }

            Section {
                ForEach(PriceRegion.allCases, id: \.self) { region in
                    row(region.name, detail: region.exampleStates, selected: appState.priceRegion == region) {
                        appState.priceRegion = region
                    }
                }
                row("US average", detail: "The same prices everywhere", selected: appState.priceRegion == nil) {
                    appState.priceRegion = nil
                }
            } header: {
                MimiSectionHeader("Or pick your region")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .navigationTitle("Where you shop")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: appState.priceRegion)
    }

    private func row(_ title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).mimiText(.body).foregroundStyle(Color.mimiInk)
                    Text(detail).mimiText(.bodySmall).foregroundStyle(Color.mimiInkMuted)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.mimiAction)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .mimiRow()
    }

    private func locate() async {
        locating = true
        problem = nil
        defer { locating = false }
        do {
            appState.priceRegion = try await RegionLocator().findRegion()
        } catch RegionLocator.Failure.denied {
            problem = "Location is off for Mimi. Pick your region below, or turn it on in Settings."
        } catch RegionLocator.Failure.outsideUS {
            problem = "That location isn’t in the U.S. Mimi’s prices are U.S. prices, so pick the region you shop in."
        } catch {
            problem = "Couldn’t find your location just now. Pick your region below."
        }
    }
}
