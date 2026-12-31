extension Session {
    var canAddMatches: Bool { pausedFrom == nil && active.count >= 4 }
}

struct MatchAddition: Sendable {
    enum Unit: Sendable, Hashable {
        case matches, perPlayer
    }

    static let range = 1...99
    private let session: Session
    let matchCount: Int

    init?(session: Session, amount: Int, unit: Unit) {
        guard session.canAddMatches, Self.range.contains(amount) else { return nil }
        self.session = session
        switch unit {
        case .matches:
            matchCount = amount
        case .perPlayer:
            matchCount = (session.active.count * amount + 3) / 4
        }
    }

    var allocation: (base: Int, extra: Int) {
        let (base, extra) = (matchCount * 4).quotientAndRemainder(dividingBy: session.active.count)
        return (base, extra)
    }

    func applying() -> Session {
        let (base, extra) = allocation
        var counts = Dictionary(uniqueKeysWithValues: session.active.map { ($0, base) })
        if extra > 0 {
            // 未入力の予定も含め、出場が少ない人、最後の出場が古い人の順に余り枠を配る。
            var history: [Card: (count: Int, last: Int)] = [:]
            for match in session.matches {
                for card in match.players {
                    history[card] = ((history[card]?.count ?? 0) + 1, match.id)
                }
            }
            let ranked = session.active.shuffled().sorted {
                (history[$0] ?? (0, 0)) < (history[$1] ?? (0, 0))
            }
            for card in ranked.prefix(extra) {
                counts[card, default: 0] += 1
            }
        }

        let first = session.matches.count + 1
        let numbers = Array(first..<(first + matchCount))
        var updated = session
        updated.matches += Scheduler.generate(counts: counts, numbers: numbers, keeping: session.matches)
        return updated
    }
}
