import SwiftUI

struct CompletionBanner: View {
    let showResults: () -> Void

    private let gold = LinearGradient(
        colors: [Color(red: 1, green: 0.97, blue: 0.8), .gold, Color(red: 0.97, green: 0.67, blue: 0.19)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 36))
                    .shadow(color: .gold.opacity(0.35), radius: 9)
                Image(systemName: "sparkle").font(.system(size: 13)).offset(x: -23, y: -17)
                Image(systemName: "sparkle").font(.system(size: 10)).offset(x: 21, y: 12)
            }
            .foregroundStyle(gold)
            .frame(width: 54, height: 54)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("全試合終了")
                    .font(.title2.bold())
                    .foregroundStyle(gold)
                    .accessibilityAddTraits(.isHeader)
                Text("お疲れさまでした！")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.mintText)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            Button(action: showResults) {
                HStack(spacing: 5) {
                    Text("結果を見る")
                    Image(systemName: "chevron.right").font(.caption.bold())
                }
                .font(.subheadline.bold())
                .lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .foregroundStyle(Color.ink)
                .background(Color.gold, in: Capsule())
            }
            .accessibilityIdentifier("showResults")
        }
        .padding(12)
        .background(LinearGradient(colors: [Color(red: 0.12, green: 0.37, blue: 0.29), .felt],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(gold, lineWidth: 1.5) }
    }
}
