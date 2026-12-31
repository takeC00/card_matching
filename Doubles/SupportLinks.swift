import SwiftUI

struct SupportLinks: View {
    private static let site = URL(string: "https://takec00.github.io/card_matching/")!

    var body: some View {
        HStack(spacing: 12) {
            link("サポート", to: Self.site)
                .accessibilityIdentifier("supportLink")
            Divider().frame(height: 16)
            link("プライバシーポリシー", to: Self.site.appending(path: "privacy.html"))
                .accessibilityIdentifier("privacyLink")
        }
        .frame(maxWidth: .infinity)
        .font(.footnote.weight(.medium))
        .foregroundStyle(Color.mintText)
    }

    private func link(_ title: String, to url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 4) {
                Text(title)
                Image(systemName: "arrow.up.right")
                    .font(.caption2.bold())
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
    }
}
