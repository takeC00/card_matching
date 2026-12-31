import SwiftUI

extension Color {
    static let felt = Color(red: 0.035, green: 0.21, blue: 0.177)
    static let gold = Color(red: 1, green: 0.86, blue: 0.51)
    static let mintText = Color(red: 0.8, green: 0.89, blue: 0.85)
    static let ink = Color(red: 0.063, green: 0.184, blue: 0.157)
    static let paper = Color(red: 1, green: 0.998, blue: 0.969)
    static let suitRed = Color(red: 0.78, green: 0.115, blue: 0.217)
    static let losingPairBackground = Color(red: 0.54, green: 0.68, blue: 0.63)
    static let losingSuitRed = Color(red: 0.46, green: 0.04, blue: 0.13)
}

struct FeltBackground: View {
    var hero = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.03, green: 0.31, blue: 0.25), .felt, .felt],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                let center = CGPoint(x: size.width * (hero ? 0.5 : 0.88), y: hero ? size.height * 0.23 : 10)
                for r in stride(from: 72.0, through: 308, by: 14) {
                    let frame = CGRect(x: center.x - r, y: center.y - r, width: 2*r, height: 2*r)
                    context.stroke(Path(ellipseIn: frame), with: .color(.mintText.opacity(0.1)), lineWidth: 0.8)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct CardFace: View {
    let card: Card
    var size: CGFloat = 17
    var color: Color?

    var body: some View {
        HStack(spacing: 4) {
            Text(verbatim: card.suit + "\u{FE0E}")
                .font(.system(size: size * 1.17, weight: .bold))
            Text(verbatim: card.rank)
                .font(.system(size: size, weight: .bold, design: .serif))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.69)
        .foregroundStyle(color ?? (card.isRed ? Color.suitRed : .ink))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.spokenName)
    }
}

extension View {
    func selectionMark(_ selected: Bool) -> some View {
        overlay {
            if selected {
                RoundedRectangle(cornerRadius: 11)
                    .stroke(Color.gold, lineWidth: 2.5)
                    .padding(-3)
            }
        }
        .overlay(alignment: .topTrailing) {
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 20, height: 20)
                    .background(Color.gold, in: Circle())
                    .overlay { Circle().stroke(Color.felt, lineWidth: 1.5) }
                    .offset(x: 4, y: -9)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(Color.ink)
            .background(Color.gold, in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct Counter: View {
    let title: String
    let unit: String
    let range: ClosedRange<Int>
    @Binding var value: Int

    var body: some View {
        VStack(spacing: 6) {
            Text(title).font(.headline)
            HStack {
                adjust(-1)
                Spacer()
                HStack(alignment: .lastTextBaseline) {
                    Text("\(value)").font(.system(size: 48, weight: .black)).monospacedDigit()
                    Text(unit).font(.subheadline.bold()).foregroundStyle(Color.mintText)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                adjust(1)
            }
        }
    }

    private func adjust(_ step: Int) -> some View {
        Button {
            if range.contains(value + step) { value += step }
        } label: {
            Image(systemName: step < 0 ? "minus" : "plus")
                .font(.title3.weight(.semibold))
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.12), in: Circle())
        }
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(title + (step < 0 ? "を減らす" : "を増やす"))
        .disabled(!range.contains(value + step))
    }
}

struct AppTitle: View {
    let availableWidth: CGFloat

    // 和文8文字、筆記体のde、2つのマークを合わせて全角約11文字分。
    private var size: CGFloat { min(33, max(1, availableWidth / 11)) }

    private static let letteringGold = LinearGradient(
        stops: [
            .init(color: Color(red: 1, green: 0.73, blue: 0.19), location: 0.14),
            .init(color: Color(red: 1, green: 0.97, blue: 0.75), location: 0.42),
            .init(color: Color(red: 1, green: 0.81, blue: 0.29), location: 0.58),
            .init(color: Color(red: 0.89, green: 0.55, blue: 0.10), location: 0.73),
            .init(color: Color(red: 1, green: 0.89, blue: 0.48), location: 0.89)
        ],
        startPoint: UnitPoint(x: 0.26, y: 0), endPoint: UnitPoint(x: 0.74, y: 1)
    )

    var body: some View {
        HStack(spacing: 2) {
            Text("トランプ").fontWeight(.black)
            Text(verbatim: "de")
                .font(.custom("SnellRoundhand-Black", fixedSize: size * 1.72))
                .foregroundStyle(Self.letteringGold)
                .shadow(color: .black.opacity(0.32), radius: 1, y: 1)
                .padding(.leading, 1)
                .padding(.trailing, 5)
                .frame(height: size * 1.2)
            Text("ダブルス").fontWeight(.black)
            outlinedSuit("suit.diamond.fill", color: Color(red: 1, green: 0.36, blue: 0.39))
            outlinedSuit("suit.spade.fill", color: .black)
        }
        .font(.system(size: size, weight: .heavy))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("トランプでダブルス")
    }

    private func outlinedSuit(_ systemName: String, color: Color) -> some View {
        let symbol = Image(systemName: systemName)
        return symbol
            .font(.system(size: size * 0.8, weight: .regular))
            .foregroundStyle(color)
            .background {
                symbol
                    .font(.system(size: size * 0.8, weight: .heavy))
                    .foregroundStyle(Color(red: 1, green: 0.92, blue: 0.70))
            }
    }
}
