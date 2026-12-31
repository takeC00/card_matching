import SwiftUI

extension RosterAction: Identifiable {
    var id: Self { self }
    var title: String { self == .join ? "途中参加" : "途中退出" }
}

struct RosterSheet: View {
    let session: Session
    let action: RosterAction
    let apply: (Session) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<Card> = []
    @State private var from: Int
    @State private var busy = false
    @State private var failed = false

    init(session: Session, action: RosterAction, apply: @escaping (Session) -> Void) {
        self.session = session
        self.action = action
        self.apply = apply
        _from = State(initialValue: session.pausedFrom ?? session.firstPending ?? 1)
    }

    private var available: [Card] {
        switch action {
        case .join: Card.deck.filter { !session.participants.contains($0) }
        case .leave: session.active.sorted()
        }
    }

    var body: some View {
        let change = RosterChange(session: session, action: action, cards: selected, from: from)
        VStack(spacing: 0) {
            Text(action.title)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(alignment: .leading) {
                    Button("キャンセル") { dismiss() }
                        .font(.subheadline)
                        .foregroundStyle(Color.mintText)
                        .accessibilityIdentifier("cancelChange")
                }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(action == .join ? "参加するカード" : "退出するカード")
                        Spacer()
                        Text("\(selected.count)人選択").foregroundStyle(Color.gold)
                    }
                    .font(.headline)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 10) {
                        ForEach(available) { card in cardButton(card) }
                    }
                    Text("変更開始位置").font(.headline).padding(.top, 4)
                    Picker("変更開始位置", selection: $from) {
                        ForEach(session.matches.filter { $0.winner == nil || $0.id == session.pausedFrom }) { match in
                            Text("第\(match.id)試合から変更").tag(match.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(.white)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
                    .overlay { RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.3)) }
                    .accessibilityIdentifier("changeFrom")
                    .disabled(session.pausedFrom != nil)
                    summary("そのまま", ids: change.retained)
                    summary(change.willPause ? "保留" : "組み直す", ids: change.affected)
                        .foregroundStyle(Color.gold)
                    Text("入力済みの試合と、指定した番号より前の試合はそのまま残ります。")
                        .foregroundStyle(Color.mintText)
                        .font(.subheadline)
                    if !selected.isEmpty && !change.isValid {
                        Text("残りの出場枠か、再開に必要な未使用の札が足りません。人数または開始位置を変更してください。")
                            .foregroundStyle(Color.gold)
                    } else if change.willPause {
                        Text("4人そろうまで対象の試合を保留します。「途中参加」で参加者を追加してください。")
                            .foregroundStyle(Color.gold)
                    }
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 5)
            }
            Button {
                busy = true
                Task {
                    let updated = await Task.detached(priority: .userInitiated) { change.applying() }.value
                    busy = false
                    if let updated {
                        apply(updated)
                        dismiss()
                    } else {
                        failed = true
                    }
                }
            } label: {
                if busy {
                    ProgressView().tint(.ink)
                } else {
                    Text(change.willPause ? "変更して試合を保留" : "\(change.affected.count)試合を組み直す")
                }
            }
            .buttonStyle(PrimaryButton())
            .disabled(!change.isValid)
            .opacity(change.isValid ? 1 : 0.5)
            .accessibilityIdentifier("applyChange")
            .padding(.vertical, 12)
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .foregroundStyle(.white)
        .presentationBackground(Color.felt)
        .presentationDragIndicator(.visible)
        .presentationDetents(action == .join ? [.large] : [.height(620), .large])
        .alert("組み直せませんでした", isPresented: $failed) {
            Button("閉じる", role: .cancel) {}
        } message: {
            Text("開始位置または人数を変更してください。")
        }
    }

    private func cardButton(_ card: Card) -> some View {
        let chosen = selected.contains(card)
        return Button {
            if chosen { selected.remove(card) } else { selected.insert(card) }
        } label: {
            CardFace(card: card, size: 18)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(chosen ? Color.paper : .mintText, in: RoundedRectangle(cornerRadius: 7))
                .overlay(alignment: .topTrailing) {
                    if chosen {
                        RoundedRectangle(cornerRadius: 10).stroke(Color.gold, lineWidth: 2).padding(-3)
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.ink, Color.gold)
                            .background(Color.gold, in: Circle()).offset(x: 5, y: -7)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .accessibilityIdentifier("selectCard\(card.id)")
    }

    private func summary(_ title: String, ids: [Int]) -> some View {
        HStack(alignment: .top) {
            Text(title)
            Spacer()
            Text(Self.ranges(for: ids))
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline.bold())
    }

    private static func ranges(for ids: [Int]) -> String {
        var ranges: [ClosedRange<Int>] = []
        for id in ids {
            if let last = ranges.last, last.upperBound + 1 == id {
                ranges[ranges.count - 1] = last.lowerBound...id
            } else {
                ranges.append(id...id)
            }
        }
        let text = ranges.map {
            $0.lowerBound == $0.upperBound ? "\($0.lowerBound)" : "\($0.lowerBound)〜\($0.upperBound)"
        }.joined(separator: "・")
        return ids.isEmpty ? "なし" : "第\(text)試合"
    }
}
