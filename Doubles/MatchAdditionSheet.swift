import SwiftUI

struct MatchAdditionSheet: View {
    let session: Session
    let apply: (Session) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var unit = MatchAddition.Unit.matches
    @State private var amount = 1
    @State private var busy = false

    var body: some View {
        let addition = MatchAddition(session: session, amount: amount, unit: unit)
        VStack(spacing: 0) {
            Text("試合を追加")
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(alignment: .leading) {
                    Button("キャンセル") { dismiss() }
                        .font(.subheadline)
                        .foregroundStyle(Color.mintText)
                        .accessibilityIdentifier("cancelAddition")
                }
            ScrollView {
                VStack(spacing: 20) {
                    Picker("試合数の指定方法", selection: $unit) {
                        Text("全体で").tag(MatchAddition.Unit.matches)
                        Text("1人あたり").tag(MatchAddition.Unit.perPlayer)
                    }
                    .pickerStyle(.segmented)
                    Counter(title: unit == .matches ? "追加する試合数" : "1人あたりの追加試合数",
                            unit: "試合", range: MatchAddition.range, value: $amount)
                    if let addition {
                        summary(addition)
                    }
                }
                .padding(.vertical, 12)
            }
            Button {
                guard let addition, !busy else { return }
                busy = true
                Task {
                    let updated = await Task.detached(priority: .userInitiated) { addition.applying() }.value
                    apply(updated)
                    dismiss()
                }
            } label: {
                if busy {
                    ProgressView().tint(.ink)
                } else if let addition {
                    Text("\(addition.matchCount)試合を追加")
                }
            }
            .buttonStyle(PrimaryButton())
            .disabled(addition == nil)
            .accessibilityIdentifier("applyAddition")
            .padding(.vertical, 12)
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .foregroundStyle(.white)
        .presentationBackground(Color.felt)
        .presentationDragIndicator(.visible)
        .presentationDetents([.height(426), .large])
    }

    private func summary(_ addition: MatchAddition) -> some View {
        VStack(spacing: 12) {
            VStack(spacing: 10) {
                HStack {
                    Label("参加中 \(session.active.count)人", systemImage: "person.2.fill")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("全\(session.matches.count)試合 → 全\(session.matches.count + addition.matchCount)試合")
                        .font(.headline).foregroundStyle(Color.gold)
                }
                .lineLimit(1).minimumScaleFactor(0.75)
                Divider()
                HStack {
                    Text("追加分の内訳").foregroundStyle(Color.mintText)
                    Spacer()
                    allocationText(addition).multilineTextAlignment(.trailing)
                }
                .font(.footnote.weight(.medium))
            }
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            Text("今の組み合わせと勝敗はそのまま残ります。")
                .font(.footnote)
                .foregroundStyle(Color.mintText)
        }
    }

    private func allocationText(_ addition: MatchAddition) -> Text {
        if session.mode == .separate {
            let red = addition.plan.redMatches
            return Text("初心者\(red)試合、経験者\(addition.matchCount - red)試合")
        }
        let (base, extra) = addition.allocation
        if base == 0 { return Text("\(extra)人が1試合") }
        if extra == 0 { return Text("全員が\(base)試合") }
        return Text("\(session.active.count - extra)人が\(base)試合、\(extra)人が\(base + 1)試合")
    }
}
