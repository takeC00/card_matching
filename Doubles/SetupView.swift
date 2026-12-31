import SwiftUI

struct SetupView: View {
    let start: (Session) -> Void
    @State private var generating = false
    @State private var players = 10
    @State private var games = 4
    @State private var checkingDeck = false

    var body: some View {
        ZStack {
            FeltBackground(hero: !checkingDeck)
            if checkingDeck {
                VStack(spacing: 12) {
                    HStack {
                        Button { checkingDeck = false } label: {
                            Image(systemName: "arrow.left").frame(width: 42, height: 44)
                        }
                        .accessibilityLabel("設定に戻る")
                        Text("使うカード").font(.title2.bold())
                        Spacer()
                        Text("\(players) 枚").bold().foregroundStyle(Color.gold)
                    }
                    Text("白い札を用意し、1人1枚ずつ引きます。")
                        .font(.subheadline)
                        .foregroundStyle(Color.mintText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DeckGrid(active: Set(Card.deck.prefix(players)))
                    Button {
                        generating = true
                        let count = players
                        let perPerson = games
                        Task {
                            let schedule = await Task.detached(priority: .userInitiated) {
                                Scheduler.initial(playerCount: count, gamesPerPlayer: perPerson)
                            }.value
                            let participants = Array(Card.deck.prefix(count))
                            start(Session(date: .now, gamesPerPlayer: perPerson,
                                          participants: participants, active: Set(participants),
                                          matches: schedule))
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
    }

    private var setup: some View {
        GeometryReader { bounds in
            ScrollView {
                VStack(spacing: 12) {
                    Spacer(minLength: 4)
                    Image("Court")
                        .resizable().scaledToFit()
                        .frame(maxHeight: min(244, bounds.size.height * 0.30))
                        .accessibilityHidden(true)
                    VStack(spacing: 7) {
                        AppTitle()
                        Text("ダブルスの試合表を作成")
                            .font(.subheadline.bold()).foregroundStyle(Color.mintText)
                    }
                    Spacer(minLength: 6)
                    Counter(title: "参加人数", unit: "人", range: 4...52, value: $players)
                    Divider()
                    Counter(title: "1人あたりの試合数", unit: "試合", range: 1...99, value: $games)
                    Spacer(minLength: 6)
                    Text("全\((players * games + 3) / 4)試合  /  1人\(games)試合\(players * games % 4 == 0 ? "" : "以上")")
                        .font(.headline).foregroundStyle(Color.gold)
                    Button { checkingDeck = true } label: {
                        Text("使うカードを確認")
                            .frame(maxWidth: .infinity)
                            .overlay(alignment: .trailing) { Image(systemName: "arrow.right").padding(.trailing) }
                    }
                    .buttonStyle(PrimaryButton())
                    .accessibilityIdentifier("checkCards")
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
                .padding(.horizontal, 22)
                .frame(minHeight: bounds.size.height)
            }
        }
    }
}

private struct Counter: View {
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
        Button { value += step } label: {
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

struct DeckGrid: View {
    let active: Set<Card>
    var retired: Set<Card> = []

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(Card.deck) { card in
                    let used = active.contains(card)
                    let left = retired.contains(card)
                    CardFace(card: card, size: 18)
                        .opacity(used ? 1 : 0)
                        .padding(.horizontal, 2)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(used ? Color.paper : Color.white.opacity(0.08),
                                    in: RoundedRectangle(cornerRadius: 6))
                        .overlay {
                            if !used {
                                Text(verbatim: card.suit + "\u{FE0E}  " + card.rank)
                                    .font(.system(size: 17, weight: .bold, design: .serif))
                                    .foregroundStyle(Color.mintText.opacity(left ? 1 : 0.65))
                                    .strikethrough(left)
                                    .accessibilityHidden(true)
                            }
                        }
                        .accessibilityValue(used ? "使用中" : left ? "退出済み" : "未使用")
                }
            }
            .padding(.vertical, 6)
        }
    }
}
