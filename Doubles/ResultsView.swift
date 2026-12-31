import SwiftUI

struct ResultsView: View {
    let session: Session
    @State private var export: ResultsExport?
    @State private var failedToRender = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("本日の結果")
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 6)
                Text(progress)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.gold)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.top, 14)

            HStack {
                Text(session.date, format: .dateTime.locale(Locale(identifier: "ja_JP")).year().month().day())
                Text("/")
                Text("参加者\(session.participants.count)人")
            }
            .foregroundStyle(Color.mintText)
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)

            ResultRow(entry: nil)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(session.standings) { entry in
                        ResultRow(entry: entry)
                    }
                }
            }
            Button {
                export = ResultsExport(session: session)
                failedToRender = export == nil
            } label: {
                Label("結果を画像で共有", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(Color.ink)
                    .background(Color.gold, in: RoundedRectangle(cornerRadius: 14))
            }
            .accessibilityIdentifier("shareResults")
            .padding(.vertical, 12)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .sheet(item: $export) { export in
            ResultShareSheet(images: export.images)
        }
        .alert("共有画像を作成できませんでした", isPresented: $failedToRender) {
            Button("閉じる", role: .cancel) {}
        }
    }

    private var progress: String {
        let completed = session.completedCount
        let total = session.matches.count
        return completed == total ? "全\(total)試合終了" : "\(completed) / \(total) 試合入力済み"
    }
}

/// 表の列幅と項目順を、画面と共有画像でそろえる。
struct ResultRow: View {
    let entry: Standing?
    var forSharing = false

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if let entry {
                    CardFace(card: entry.card, size: 19)
                        .frame(width: 74, height: 30)
                        .background(Color.paper, in: RoundedRectangle(cornerRadius: 6))
                } else {
                    Text("カード")
                }
            }
            .frame(width: 80)
            Text(entry.map { String($0.games) } ?? "試合")
                .frame(maxWidth: .infinity)
            Text(entry.map { String($0.wins) } ?? "勝")
                .frame(maxWidth: .infinity)
                .fontWeight(.bold)
                .foregroundStyle(entry == nil ? heading : (forSharing ? Color.felt : Color.gold))
            Text(entry.map { String($0.losses) } ?? "敗")
                .frame(maxWidth: .infinity)
            Text(entry?.winRate ?? "勝率")
                .frame(width: 66)
        }
        .font(entry == nil ? .footnote.bold() : .body.weight(.semibold))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .foregroundStyle(entry == nil ? heading : (forSharing ? Color.ink : Color.white))
        .frame(minHeight: entry == nil ? 37 : (forSharing ? 49 : 44))
        .overlay(alignment: .bottom) {
            Rectangle().fill((forSharing ? Color.ink : .white).opacity(0.2)).frame(height: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenResult)
    }

    private var heading: Color { forSharing ? .felt : .mintText }

    private var spokenResult: String {
        guard let entry else { return "カード、試合数、勝ち、負け、勝率" }
        let record = "\(entry.card.spokenName)、\(entry.games)試合、\(entry.wins)勝、\(entry.losses)敗"
        return entry.games == 0 ? record : record + "、勝率\(entry.winRate)"
    }
}
