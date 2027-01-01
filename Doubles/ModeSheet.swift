import SwiftUI

extension GenerationMode {
    var title: String {
        switch self {
        case .simple: "シンプル"
        case .balanced: "レベル均等"
        case .separate: "レベル別"
        }
    }

    fileprivate var explanation: String {
        switch self {
        case .simple: "レベルを問わず、ランダムに組みます。"
        case .balanced: "初心者と経験者が1人ずつのペア同士を優先します。"
        case .separate: "初心者だけの試合と経験者だけの試合に分けます。"
        }
    }
}

struct ModeSheet: View {
    @Binding var mode: GenerationMode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text("生成モード")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(alignment: .trailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Color.mintText)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("閉じる")
                }
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(GenerationMode.allCases, id: \.self) { option in
                        modeButton(option)
                    }
                    Text("レベル均等・レベル別で配るカード")
                        .font(.footnote.bold())
                        .foregroundStyle(Color.mintText)
                        .padding(.top, 8)
                    LevelLegend()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 2)
            }
            Divider()
            SupportLinks()
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .foregroundStyle(.white)
        .presentationBackground(Color.felt)
        .presentationDragIndicator(.visible)
        .presentationDetents([.height(559), .large])
    }

    private func modeButton(_ option: GenerationMode) -> some View {
        let selected = option == mode
        return Button {
            mode = option
            dismiss()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(option.title)
                        .font(.headline)
                        .foregroundStyle(selected ? Color.gold : .white)
                    Text(option.explanation)
                        .font(.subheadline)
                        .foregroundStyle(Color.mintText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(selected ? Color.gold : .mintText.opacity(0.6))
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selected ? Color.gold : .white.opacity(0.18), lineWidth: selected ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("mode-" + option.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

}

struct LevelLegend: View {
    var cards: Set<Card>?

    var body: some View {
        HStack(spacing: 8) {
            ForEach([true, false], id: \.self) { red in
                LevelLabel(red: red, count: cards?.filter { $0.isRed == red }.count)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

struct LevelLabel: View {
    let red: Bool
    var count: Int?
    private var name: String { red ? "初心者" : "経験者" }

    var body: some View {
        HStack(spacing: 7) {
            Text(verbatim: red ? "♥︎ ♦︎" : "♠︎ ♣︎")
                .font(.title3.bold())
                .foregroundStyle(red ? Color.suitRed : Color.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 6))
                .accessibilityLabel(red ? "赤のハートとダイヤ" : "黒のスペードとクラブ")
            Text(name + (count.map { " \($0)人" } ?? "")).font(.subheadline.bold())
        }
        .lineLimit(1).minimumScaleFactor(0.75)
        .accessibilityElement(children: .combine)
    }
}
