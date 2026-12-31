enum RosterAction: Sendable {
    case join, leave
}

/// Previews are pure. Random assignment happens only after confirmation.
struct RosterChange: Sendable {
    private let draft: Session
    private let fixed: [Match]
    private let pending: [Match]
    private let arrivals: Set<Card>

    var retained: [Int] { fixed.map(\.id) }
    var affected: [Int] { pending.map(\.id) }
    var willPause: Bool { draft.pausedFrom != nil }
    let isValid: Bool

    init(session: Session, action: RosterAction, cards: Set<Card>, from: Int) {
        fixed = session.matches.filter { $0.id < from || $0.winner != nil }
        pending = session.matches.filter { $0.id >= from && $0.winner == nil }

        let unused = Set(Card.deck).subtracting(session.participants)
        let available = action == .join ? unused : session.active
        var next = session
        switch action {
        case .join:
            next.participants = (session.participants + cards).sorted()
            next.active.formUnion(cards)
            for card in cards { next.joinedFrom[card] = from }
        case .leave:
            next.active.subtract(cards)
        }

        // Players added during a pause have no slots until play resumes.
        var entering = action == .join ? cards : []
        if session.pausedFrom != nil {
            let unseen = next.active.subtracting(session.matches.flatMap(\.players))
            entering.formUnion(unseen.filter { next.joinedFrom[$0] == from })
        }
        arrivals = entering

        // When a second edit starts earlier, not everyone may have arrived yet.
        let first = pending.first?.id ?? from
        let ready = next.active.filter { next.joinedFrom[$0, default: 1] <= first }
        let remaining = unused.subtracting(cards)
        let canResume: Bool
        if next.mode == .separate {
            // 同じ色の4人で1試合。赤と黒の新規参加者で最後の1枠を共有できない。
            var missing = 0
            var neededGames = 0
            var enoughCards = true
            for red in [true, false] {
                let count = ready.filter { $0.isRed == red }.count
                let total = next.active.filter { $0.isRed == red }.count
                let shortage = count == 0 && !(1...3).contains(total) ? 0 : max(0, 4 - count)
                missing += shortage
                neededGames += (entering.filter { $0.isRed == red }.count + shortage + 3) / 4
                if shortage > remaining.filter({ $0.isRed == red }).count { enoughCards = false }
            }
            if ready.isEmpty && missing == 0 {
                enoughCards = [true, false].contains { red in remaining.filter { $0.isRed == red }.count >= 4 }
            }
            next.pausedFrom = missing > 0 || ready.isEmpty ? from : nil
            canResume = enoughCards && neededGames <= pending.count
        } else {
            let missing = max(0, 4 - ready.count)
            next.pausedFrom = missing > 0 ? from : nil
            canResume = remaining.count >= missing && entering.count + missing <= 4 * pending.count
        }
        draft = next
        isValid = !cards.isEmpty && cards.isSubset(of: available)
            && session.matches.contains { $0.id == from } && !pending.isEmpty
            && (session.pausedFrom == nil || session.pausedFrom == from)
            && canResume
    }

    func applying() -> Session? {
        guard isValid else { return nil }
        guard !willPause else { return draft }

        var result = draft
        var schedule = fixed
        let newcomers = arrivals.shuffled()
        let reserved = arrivalSlots()
        var required = arrivals
        var start = 0
        var assigned = 0

        // Split only where a previous join changes eligibility. Even a later
        // reschedule must not move someone into a pre-arrival match.
        while start < pending.count {
            let number = pending[start].id
            let eligible = draft.active.filter { draft.joinedFrom[$0, default: 1] <= number }
            let boundary = draft.joinedFrom.values.filter { $0 > number }.min() ?? Int.max
            let group = pending[start...].prefix { $0.id < boundary }
            let end = start + group.count
            if draft.mode == .separate {
                // 後から参加した色は4人そろった区間から組む。新規参加者は色ごとに出番を確保する。
                var playable = Set<Card>()
                var selected = Set<Card>()
                var slots = group.count
                for red in [true, false] {
                    let level = eligible.filter { $0.isRed == red }
                    guard level.count >= 4 else { continue }
                    playable.formUnion(level)
                    let entrants = required.intersection(level).prefix(slots * 4)
                    selected.formUnion(entrants)
                    slots -= (entrants.count + 3) / 4
                }
                guard let plan = SchedulePlan(players: playable, mode: .separate, total: group.count,
                                             keeping: schedule, required: selected) else { return nil }
                schedule += plan.generate(numbers: group.map(\.id), keeping: schedule)
                required.subtract(selected)
                start = end
                continue
            }
            var counts = [Card: Int]()
            for match in group {
                for player in match.players where eligible.contains(player) {
                    counts[player, default: 0] += 1
                }
            }

            let limit = reserved * end / pending.count
            for index in assigned..<limit {
                counts[newcomers[index % newcomers.count], default: 0] += 1
            }
            assigned = limit
            guard rebalance(&counts, eligible: eligible, games: group.count, extras: &result.extraCounts) else { return nil }

            schedule += Scheduler.generate(counts: counts, numbers: group.map(\.id), keeping: schedule,
                                           balanced: draft.mode == .balanced)
            start = end
        }
        result.matches = schedule.sorted { $0.id < $1.id }
        return result
    }

    /// Aim for the incumbents' remaining average, capped at a fair share
    /// when a large group arrives. Give each new player at least one game.
    private func arrivalSlots() -> Int {
        guard !arrivals.isEmpty else { return 0 }
        let original = draft.active.subtracting(arrivals)
        let remaining = pending.reduce(0) { total, match in
            total + match.players.lazy.filter { original.contains($0) }.count
        }
        let average = (remaining + original.count / 2) / max(1, original.count)
        let fairShare = (pending.count * 4 * arrivals.count + draft.active.count - 1) / draft.active.count
        return max(arrivals.count, min(fairShare, average * arrivals.count))
    }

    private func rebalance(
        _ counts: inout [Card: Int], eligible: Set<Card>, games: Int, extras: inout [Card: Int]
    ) -> Bool {
        var deficit = games * 4 - counts.values.reduce(0, +)
        let incumbents = eligible.subtracting(arrivals)
        while deficit < 0 {
            // Shuffle before ranking to choose randomly among equal candidates.
            guard let donor = incumbents.shuffled().max(by: {
                (counts[$0, default: 0], extras[$0, default: 0])
                    < (counts[$1, default: 0], extras[$1, default: 0])
            }) else { return false }
            counts[donor, default: 0] -= 1
            deficit += 1
        }
        while deficit > 0 {
            let candidates = eligible.filter { counts[$0, default: 0] < games }
            guard let substitute = candidates.shuffled().min(by: {
                (extras[$0, default: 0], counts[$0, default: 0])
                    < (extras[$1, default: 0], counts[$1, default: 0])
            }) else { return false }
            counts[substitute, default: 0] += 1
            extras[substitute, default: 0] += 1
            deficit -= 1
        }
        return true
    }
}
