extension Session {
    var canAddMatches: Bool { pausedFrom == nil && SchedulePlan.canPlay(active, mode: mode) }
}

struct MatchAddition: Sendable {
    enum Unit: Sendable, Hashable {
        case matches, perPlayer
    }

    static let range = 1...99
    private let session: Session
    let plan: SchedulePlan
    var matchCount: Int { plan.matchCount }

    init?(session: Session, amount: Int, unit: Unit) {
        guard session.canAddMatches, Self.range.contains(amount) else { return nil }
        self.session = session
        let preview: SchedulePlan?
        switch unit {
        case .matches:
            preview = SchedulePlan(players: session.active, mode: session.mode, total: amount, keeping: session.matches)
        case .perPlayer:
            preview = SchedulePlan(players: session.active, mode: session.mode, perPlayer: amount)
        }
        guard let preview else { return nil }
        plan = preview
    }

    var allocation: (base: Int, extra: Int) {
        let (base, extra) = (matchCount * 4).quotientAndRemainder(dividingBy: session.active.count)
        return (base, extra)
    }

    func applying() -> Session {
        let first = session.matches.count + 1
        let numbers = Array(first..<(first + matchCount))
        var updated = session
        updated.matches += plan.generate(numbers: numbers, keeping: session.matches)
        return updated
    }
}
