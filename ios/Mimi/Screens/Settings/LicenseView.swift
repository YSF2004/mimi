import SwiftUI
import MimiCore

/// A bundled license file, shown as plain text.
struct LicenseView: View {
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
