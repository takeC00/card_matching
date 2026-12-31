import SwiftUI

struct MatchListView: View {
    let session: Session
    let save: (Session) -> Void
    let showResults: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pendingOnly = false
    @State private var last: ScoreEdit?
    @State private var correcting: Match?
    @State private var changing: RosterAction?
    @State private var addingMatches = false
    @State private var lockedUntil = Date.distantPast

    private var pending: Int { session.matches.count - session.completedCount }

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(spacing: 8) {
                actionButton(RosterAction.join.title, icon: "person.badge.plus",
                             disabled: pending == 0 || session.participants.count == 52) { changing = .join }
                    .accessibilityIdentifier("join")
                actionButton(RosterAction.leave.title, icon: "person.badge.minus",
                             disabled: pending == 0 || session.active.isEmpty) { changing = .leave }
                    .accessibilityIdentifier("leave")
                actionButton("試合追加", icon: "plus.circle", disabled: !session.canAddMatches) {
                    addingMatches = true
                }
                .foregroundStyle(Color.gold)
                .accessibilityIdentifier("addMatches")
            }
            .padding(.bottom, 12)
            if session.pausedFrom != nil {
                Text(session.mode == .separate
                     ? "試合を保留中です。「途中参加」で人数の足りない色を4人にしてください。"
                     : "試合を保留中です。「途中参加」で4人そろうと再開します。")
                    .font(.footnote).foregroundStyle(Color.gold).padding(.bottom, 10)
            }
            filters
            VStack(spacing: 0) {
                if pending == 0 {
                    CompletionBanner(showResults: showResults)
                        .padding(.vertical, 12)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
                matchList
            }
            .clipped()
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.52, bounce: 0.16),
                       value: pending == 0)
            .sensoryFeedback(.success, trigger: pending == 0) { _, complete in complete }
            if let last {
                undoBar(last)
            }
        }
        .padding(.horizontal, 18)
        .sheet(item: $changing) { action in
            RosterSheet(session: session, action: action, apply: saveSchedule)
        }
        .sheet(isPresented: $addingMatches) {
            MatchAdditionSheet(session: session, apply: saveSchedule)
        }
        .confirmationDialog(
            correcting.map { "第\($0.id)試合の記録を訂正" } ?? "",
            isPresented: Binding(get: { correcting != nil }, set: { if !$0 { correcting = nil } }),
            titleVisibility: .visible, presenting: correcting
        ) { match in
            let other: Side = match.winner == .left ? .right : .left
            let label = match.team(other).map(\.shortName).joined(separator: "・")
            Button("\(label)の勝ちに変更") { record(other, for: match.id) }
            if session.canClearResult(match.id) {
                Button("未入力に戻す", role: .destructive) { record(nil, for: match.id) }
            }
            Button("キャンセル", role: .cancel) {}
        } message: { match in
            if !session.canClearResult(match.id) {
                Text("試合を保留している間は勝者のみ変更できます。")
            }
        }
    }

    private func saveSchedule(_ updated: Session) {
        last = nil
        save(updated)
    }

    private var matchList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if pendingOnly && pending == 0 {
                        Button("すべての試合を表示") { pendingOnly = false }
                            .buttonStyle(.bordered)
                            .foregroundStyle(Color.gold)
                            .padding(.top, 16)
                    }
                    ForEach(pendingOnly ? session.matches.filter { $0.winner == nil } : session.matches) { match in
                        matchRow(match)
                    }
                }
            }
            .id(pendingOnly)
            .onChange(of: session.matches.count) { previous, current in
                if current > previous { proxy.scrollTo(previous + 1, anchor: .top) }
            }
        }
    }

    private func actionButton(_ title: String, icon: String, disabled: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .lineLimit(1).minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(.white.opacity(0.085), in: RoundedRectangle(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.2)) }
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.45 : 1)
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("試合一覧").font(.title.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                Text(pending == 0 ? "全\(session.matches.count)試合完了" :
                        "\(session.completedCount) / \(session.matches.count) 試合入力済み")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.gold)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            ProgressView(value: Double(session.completedCount), total: Double(session.matches.count))
                .tint(.gold)
        }
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private var filters: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                filterButton("すべて", total: session.matches.count, only: false)
                filterButton("未入力のみ", total: pending, only: true)
            }
            .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 11))
            .overlay { RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(0.18)) }
            if !pendingOnly || pending > 0 {
                Label(pending == 0 ? "記録済みのペアをタップして訂正" : "勝ったペアをタップ",
                      systemImage: "hand.tap")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.mintText)
                    .padding(.vertical, 10)
            }
            Divider()
        }
    }

    private func filterButton(_ title: String, total: Int, only: Bool) -> some View {
        let selected = pendingOnly == only
        return Button { pendingOnly = only } label: {
            HStack(spacing: 6) {
                Text(title)
                Text("\(total)")
                    .monospacedDigit()
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(selected ? .black.opacity(0.09) : .white.opacity(0.14), in: Capsule())
            }
            .font(.subheadline.bold())
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 40)
            .foregroundStyle(selected ? Color.ink : .white)
            .background(selected ? Color.gold : .clear, in: RoundedRectangle(cornerRadius: 9))
            .padding(2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(only ? "pending" : "all")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func matchRow(_ match: Match) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(verbatim: String(format: "%02d", match.id))
                    .font(.caption.bold()).monospacedDigit()
                    .foregroundStyle(Color.mintText)
                    .frame(minWidth: 20)
                if session.isPaused(match) {
                    Text("参加者待ち").frame(maxWidth: .infinity).foregroundStyle(Color.mintText)
                } else {
                    team(match, .left)
                    Text("vs").font(.caption2.bold()).foregroundStyle(Color.mintText)
                    team(match, .right)
                }
            }
            .padding(.trailing, 6)
            .padding(.vertical, 12)
            Divider()
        }
    }

    private func team(_ match: Match, _ side: Side) -> some View {
        let cards = match.team(side)
        let won = match.winner == side
        let lost = match.winner != nil && !won
        return Button {
            guard Date.now >= lockedUntil else { return }
            if match.winner != nil {
                correcting = match
            } else {
                record(side, for: match.id)
                if pendingOnly { lockedUntil = .now + 0.4 }
            }
        } label: {
            HStack(spacing: 2) {
                teamCard(cards[0], lost: lost)
                Rectangle().fill(Color.ink.opacity(0.14)).frame(width: 1, height: 24)
                teamCard(cards[1], lost: lost)
            }
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(lost ? Color.losingPairBackground : Color.paper, in: RoundedRectangle(cornerRadius: 8))
            .selectionMark(won)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("第\(match.id)試合 " + cards.map(\.spokenName).joined(separator: "と"))
        .accessibilityValue(won ? "勝ち" : lost ? "負け" : "未入力")
        .accessibilityHint(match.winner == nil ? "勝ちを記録" : "勝敗を訂正")
        .accessibilityIdentifier("match\(match.id)-\(side.rawValue)")
    }

    private func teamCard(_ card: Card, lost: Bool) -> some View {
        CardFace(card: card, size: 18, color: lost && card.isRed ? .losingSuitRed : nil)
            .frame(maxWidth: .infinity)
    }

    private func record(_ winner: Side?, for id: Int) {
        var updated = session
        guard let edit = updated.setWinner(winner, for: id) else { return }
        last = edit
        save(updated)
    }

    private func undoBar(_ edit: ScoreEdit) -> some View {
        HStack(spacing: 6) {
            Text("第\(edit.matchID)試合")
            if let side = edit.current, let match = session.matches.first(where: { $0.id == edit.matchID }) {
                ForEach(match.team(side)) { card in
                    CardFace(card: card, size: 14)
                        .padding(4).background(Color.paper, in: RoundedRectangle(cornerRadius: 5))
                }
                Text("の勝ち")
            } else {
                Text("を未入力に変更")
            }
            Spacer(minLength: 0)
            Button {
                var updated = session
                updated.undo(edit)
                last = nil
                lockedUntil = .distantPast
                save(updated)
            } label: {
                Label("取り消す", systemImage: "arrow.uturn.backward")
                    .foregroundStyle(Color.gold)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("undo")
        }
        .font(.footnote.bold()).lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 10)
        .background(Color.felt, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).stroke(Color.gold.opacity(0.65)) }
        .padding(.vertical, 8)
    }
}
