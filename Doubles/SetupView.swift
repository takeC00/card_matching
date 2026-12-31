import SwiftUI

struct SetupView: View {
    let start: (Session) -> Void
    @State private var generating = false
    @State private var players = 10
    @State private var games = 4
    @State private var checkingDeck = false
    @State private var mode = GenerationMode.simple
    @State private var showingModes = false
    @State private var beginners = 5
    @State private var experienced = 5

    private var participants: [Card] {
        mode == .simple ? Array(Card.deck.prefix(players))
            : Card.levelCards(beginners: beginners, experienced: experienced)
    }

    private var plan: SchedulePlan? {
        SchedulePlan(players: Set(participants), mode: mode, perPlayer: games)
    }

    var body: some View {
        ZStack {
            FeltBackground(hero: !checkingDeck)
            if checkingDeck, let plan {
                VStack(spacing: 12) {
                    HStack {
                        Button { checkingDeck = false } label: {
                            Image(systemName: "arrow.left").frame(width: 42, height: 44)
                        }
                        .accessibilityLabel("設定に戻る")
                        Text("使うカード").font(.title2.bold())
                        Spacer()
                        Text("\(participants.count) 枚").bold().foregroundStyle(Color.gold)
                    }
                    if mode == .simple {
                        Text("白い札を用意し、1人1枚ずつ引きます。")
                            .font(.subheadline)
                            .foregroundStyle(Color.mintText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        LevelLegend(cards: plan.players)
                    }
                    DeckGrid(active: plan.players)
                    Button {
                        generating = true
                        let perPerson = games
                        Task {
                            let schedule = await Task.detached(priority: .userInitiated) {
                                plan.generate(numbers: Array(1...plan.matchCount), keeping: [])
                            }.value
                            start(Session(date: .now, gamesPerPlayer: perPerson,
                                          participants: plan.players.sorted(), active: plan.players,
                                          matches: schedule, mode: plan.mode))
                        }
                    } label: {
                        if generating {
                            ProgressView().tint(.ink)
                        } else {
                            Label("試合一覧を開く", systemImage: "list.bullet")
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .accessibilityIdentifier("startSession")
                    .padding(.bottom, 16)
                }
                .disabled(generating)
                .padding(.horizontal, 20)
            } else {
                setup
            }
        }
        .foregroundStyle(.white)
        .sheet(isPresented: $showingModes) {
            ModeSheet(mode: $mode)
        }
        .onChange(of: mode) { old, new in
            if new == .simple {
                players = max(4, beginners + experienced)
            } else if old == .simple && players != beginners + experienced {
                beginners = players / 2
                experienced = players - beginners
            }
        }
    }

    private var setup: some View {
        let inset: CGFloat = 22
        return GeometryReader { bounds in
            ScrollView {
                VStack(spacing: 12) {
                    Spacer(minLength: 4)
                    Image("Court")
                        .resizable().scaledToFit()
                        .frame(maxHeight: min(244, bounds.size.height * 0.30))
                        .accessibilityHidden(true)
                    VStack(spacing: 7) {
                        AppTitle(availableWidth: bounds.size.width - 2 * inset)
                        Text("ダブルスの試合表を作成")
                            .font(.subheadline.bold()).foregroundStyle(Color.mintText)
                    }
                    Spacer(minLength: 6)
                    if mode == .simple {
                        Counter(title: "参加人数", unit: "人", range: 4...52, value: $players)
                    } else {
                        VStack(spacing: 6) {
                            LevelCounter(red: true, value: $beginners)
                            LevelCounter(red: false, value: $experienced)
                        }
                    }
                    Divider()
                    Counter(title: "1人あたりの試合数", unit: "試合", range: 1...99, value: $games)
                    Spacer(minLength: 6)
                    if let plan {
                        let rounded = plan.matchCount * 4 > participants.count * games
                        Text("全\(plan.matchCount)試合  /  1人\(games)試合\(rounded ? "以上" : "")")
                            .font(.headline).foregroundStyle(Color.gold)
                    } else {
                        Text(validationMessage)
                            .font(.subheadline.bold()).foregroundStyle(Color.gold)
                            .multilineTextAlignment(.center)
                    }
                    Button { checkingDeck = true } label: {
                        Text("使うカードを確認")
                            .frame(maxWidth: .infinity)
                            .overlay(alignment: .trailing) { Image(systemName: "arrow.right").padding(.trailing) }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(plan == nil)
                    .opacity(plan == nil ? 0.45 : 1)
                    .accessibilityIdentifier("checkCards")
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
                .overlay(alignment: .topTrailing) { modeButton }
                .padding(.horizontal, inset)
                .frame(minHeight: bounds.size.height)
            }
        }
    }

    private var modeButton: some View {
        Button { showingModes = true } label: {
            HStack(spacing: 7) {
                Text(mode.title).font(.subheadline.bold())
                Image(systemName: "gearshape.fill").font(.title3)
            }
            .foregroundStyle(Color.gold)
            .padding(.horizontal, 13)
            .frame(height: 38)
            .background(Color.felt.opacity(0.85), in: Capsule())
            .overlay { Capsule().stroke(Color.gold.opacity(0.42)) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("生成モード")
        .accessibilityValue(mode.title)
        .accessibilityIdentifier("generationMode")
    }

    private var validationMessage: String {
        if mode == .separate {
            if (1...3).contains(beginners) { return "初心者は4人以上、または0人にしてください。" }
            if (1...3).contains(experienced) { return "経験者は4人以上、または0人にしてください。" }
        }
        return "参加人数は合計4人以上にしてください。"
    }
}

private struct LevelCounter: View {
    let red: Bool
    @Binding var value: Int

    var body: some View {
        HStack(spacing: 6) {
            LevelLabel(red: red)
            Spacer(minLength: 0)
            adjust(-1)
            Text("\(value)人")
                .font(.title2.bold()).monospacedDigit()
                .frame(minWidth: 62)
            adjust(1)
        }
    }

    private func adjust(_ step: Int) -> some View {
        Button {
            if (0...26).contains(value + step) { value += step }
        } label: {
            Image(systemName: step < 0 ? "minus" : "plus")
                .font(.headline)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.12), in: Circle())
        }
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel((red ? "初心者" : "経験者") + (step < 0 ? "を減らす" : "を増やす"))
        .disabled(!(0...26).contains(value + step))
    }
}

struct DeckGrid: View {
    let active: Set<Card>
    var retired: Set<Card> = []

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(Card.deck) { card in
                    let used = active.contains(card)
                    let left = retired.contains(card)
                    CardFace(card: card, size: 18, color: used ? nil : Color.mintText.opacity(left ? 1 : 0.65))
                        .strikethrough(left)
                        .padding(.horizontal, 2)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(used ? Color.paper : Color.white.opacity(0.08),
                                    in: RoundedRectangle(cornerRadius: 6))
                        .accessibilityValue(used ? "使用中" : left ? "退出済み" : "未使用")
                }
            }
            .padding(.vertical, 6)
        }
    }
}
