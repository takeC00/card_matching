extension Card {
    static func levelCards(beginners: Int, experienced: Int) -> [Card] {
        let red = deck.filter(\.isRed).prefix(beginners)
        let black = deck.filter { !$0.isRed }.prefix(experienced)
        return (red + black).sorted()
    }
}

/// 生成前の試合数表示と実際の組み合わせ生成に同じ人数・試合数を使う。
struct SchedulePlan: Sendable {
    let mode: GenerationMode
    let players: Set<Card>
    let matchCount: Int
    let redMatches: Int
    private let required: Set<Card>

    static func canPlay(_ players: Set<Card>, mode: GenerationMode) -> Bool {
        guard players.count >= 4 else { return false }
        guard mode == .separate else { return true }
        let red = players.filter(\.isRed).count
        return (red == 0 || red >= 4) && (red == players.count || players.count - red >= 4)
    }

    init?(players: Set<Card>, mode: GenerationMode, perPlayer: Int) {
        guard Self.canPlay(players, mode: mode), (1...99).contains(perPlayer) else { return nil }
        self.mode = mode
        self.players = players
        required = []
        let red = mode == .separate ? players.filter(\.isRed).count : 0
        redMatches = (red * perPlayer + 3) / 4
        matchCount = redMatches + ((players.count - red) * perPlayer + 3) / 4
    }

    init?(players: Set<Card>, mode: GenerationMode, total: Int, keeping: [Match], required: Set<Card> = []) {
        guard Self.canPlay(players, mode: mode), total > 0, required.isSubset(of: players),
              required.count <= total * 4 else { return nil }
        self.mode = mode
        self.players = players
        self.required = required
        matchCount = total
        guard mode == .separate else { redMatches = 0; return }
        let red = players.filter(\.isRed)
        let black = players.subtracting(red)
        guard !red.isEmpty, !black.isEmpty else {
            redMatches = red.isEmpty ? 0 : total
            return
        }

        // 1試合ずつ繰り返し追加したときも、片方の色に偏らないようにする。
        let minRed = (red.intersection(required).count + 3) / 4
        let maxRed = total - (black.intersection(required).count + 3) / 4
        guard minRed <= maxRed else { return nil }
        var redSlots = 0
        var blackSlots = 0
        for match in keeping {
            for card in match.players where players.contains(card) {
                if card.isRed { redSlots += 1 } else { blackSlots += 1 }
            }
        }
        let ideal = Double((redSlots + blackSlots + 4 * total) * red.count) / Double(players.count)
        redMatches = min(maxRed, max(minRed, Int(((ideal - Double(redSlots)) / 4).rounded())))
    }

    func generate(numbers: [Int], keeping: [Match]) -> [Match] {
        precondition(numbers.count == matchCount)
        guard mode == .separate else {
            return generateGroup(players, numbers: numbers, keeping: keeping)
        }
        var redNumbers = [Int]()
        var blackNumbers = [Int]()
        // 各色の試合を試合表全体に分散させる。
        for (index, number) in numbers.enumerated() {
            let target = ((index + 1) * redMatches + matchCount / 2) / matchCount
            if redNumbers.count < target { redNumbers.append(number) }
            else { blackNumbers.append(number) }
        }
        let red = players.filter(\.isRed)
        let beginners = generateGroup(red, numbers: redNumbers, keeping: keeping)
        let experienced = generateGroup(players.subtracting(red), numbers: blackNumbers, keeping: keeping)
        return (beginners + experienced).sorted { $0.id < $1.id }
    }

    private func generateGroup(_ group: Set<Card>, numbers: [Int], keeping: [Match]) -> [Match] {
        guard !numbers.isEmpty else { return [] }
        let (base, extra) = (4 * numbers.count).quotientAndRemainder(dividingBy: group.count)
        var counts = Dictionary(uniqueKeysWithValues: group.map { ($0, base) })
        if extra > 0 {
            var history: [Card: (count: Int, last: Int)] = [:]
            for match in keeping {
                for card in match.players {
                    history[card] = ((history[card]?.count ?? 0) + 1, match.id)
                }
            }
            let ranked = group.shuffled().sorted {
                if base == 0, required.contains($0) != required.contains($1) { return required.contains($0) }
                return (history[$0] ?? (0, 0)) < (history[$1] ?? (0, 0))
            }
            let extras = mode == .balanced
                ? balancedExtras(ranked, base: base, extra: extra, total: numbers.count, history: history)
                : Array(ranked.prefix(extra))
            for card in extras { counts[card, default: 0] += 1 }
        }
        return Scheduler.generate(counts: counts, numbers: numbers, keeping: keeping, balanced: mode == .balanced)
    }

    // 各色の合計枠が偶数なら、赤黒同士や同色4人の試合を組みやすい。
    private func balancedExtras(_ ranked: [Card], base: Int, extra: Int, total: Int,
                                history: [Card: (count: Int, last: Int)]) -> [Card] {
        let red = ranked.filter(\.isRed)
        let black = ranked.filter { !$0.isRed }
        let preferred = ranked.prefix(extra).filter(\.isRed).count
        let lower = max(0, extra - black.count)
        let upper = min(extra, red.count)
        func cost(_ additionalRed: Int) -> (Int, Int, Int, Int, Int) {
            let r = red.count * base + additionalRed
            let b = total * 4 - r
            func mismatches(_ slots: Int, _ size: Int) -> Int {
                if size < 2 { return slots }
                if size == 3, slots > total * 2 { return slots - total * 2 }
                return slots % 2
            }
            // 一方が1人だけの場合、奇数枠を常に避けると少数側の出番がなくなる。
            let past = (red.prefix(additionalRed) + black.prefix(extra - additionalRed))
                .reduce(0) { $0 + (history[$1]?.count ?? 0) }
            let rotate = base == 0 && (red.count == 1 || black.count == 1)
            return (rotate ? past : 0, max(mismatches(r, red.count), mismatches(b, black.count)),
                    past, abs(r - b), abs(preferred - additionalRed))
        }
        let count = (lower...upper).min { cost($0) < cost($1) } ?? preferred
        return Array(red.prefix(count) + black.prefix(extra - count))
    }
}
