import SwiftUI

struct SupportLinks: View {
    private static let site = URL(string: "https://takec00.github.io/card_matching/")!
    private static let apps = URL(string: "https://takec00.github.io/apps/")!

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    support
                    Divider().frame(height: 16)
                    privacy
                }
                VStack(spacing: 0) {
                    support
                    privacy
                }
            }
            link("開発者の他のアプリ", to: Self.apps)
                .accessibilityIdentifier("otherAppsLink")
        }
        .frame(maxWidth: .infinity)
        .font(.footnote.weight(.medium))
        .foregroundStyle(Color.mintText)
    }

    private var support: some View {
        link("サポート", to: Self.site)
            .accessibilityIdentifier("supportLink")
    }

    private var privacy: some View {
        link("プライバシーポリシー", to: Self.site.appending(path: "privacy.html"))
            .accessibilityIdentifier("privacyLink")
    }

    private func link(_ title: String, to url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 4) {
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "arrow.up.right")
                    .font(.caption2.bold())
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
    }
}
