import SwiftUI

struct DayView: View {
    let session: Session
    let save: (Session) -> Void
    let reset: () -> Void

    private enum Tab: String, CaseIterable {
        case cards = "カード"
        case matches = "試合一覧"
        case results = "結果"

        var icon: String {
            switch self {
            case .cards: "rectangle.on.rectangle.angled"
            case .matches: "list.bullet"
            case .results: "chart.bar.fill"
            }
        }
    }

    @State private var tab = Tab.matches
    @State private var confirmingReset = false

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case .cards:
                    cards
                case .matches:
                    MatchListView(session: session, save: save) { tab = .results }
                case .results:
                    ResultsView(session: session)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            HStack(spacing: 0) {
                ForEach(Tab.allCases, id: \.self) { item in
                    let selected = item == tab
                    Button { tab = item } label: {
                        VStack(spacing: 5) {
                            Capsule().fill(selected ? Color.gold : .clear).frame(width: 40, height: 3)
                            Image(systemName: item.icon).font(.title3).frame(height: 24)
                            Text(item.rawValue).font(.caption.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 6)
                        .foregroundStyle(selected ? Color.gold : .mintText)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("tab-" + item.rawValue)
                }
            }
        }
        .foregroundStyle(.white)
        .background { FeltBackground() }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("使うカード").font(.title.bold())
                Spacer()
                Text("参加中 \(session.active.count)人").bold().foregroundStyle(Color.gold)
            }
            if session.mode != .simple {
                Text("\(session.mode.title)モード").font(.subheadline.bold()).foregroundStyle(Color.gold)
                LevelLegend(cards: session.active)
            }
            Text("白い札は参加中、取り消し線の札は退出済みです。")
                .font(.footnote).foregroundStyle(Color.mintText)
            DeckGrid(active: session.active, retired: Set(session.participants).subtracting(session.active))
            Button { confirmingReset = true } label: {
                Label("試合表を作り直す", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityIdentifier("resetDay")
            .confirmationDialog("本日の試合表と戦績を消去して、最初から作り直しますか？",
                                isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("消去して作り直す", role: .destructive, action: reset)
                Button("キャンセル", role: .cancel) {}
            }
            SupportLinks()
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }
}
