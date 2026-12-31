enum Scheduler {
    static func initial(playerCount: Int, gamesPerPlayer: Int) -> [Match] {
        let players = Set(Card.deck.prefix(playerCount))
        guard let plan = SchedulePlan(players: players, mode: .simple, perPlayer: gamesPerPlayer) else { return [] }
        return plan.generate(numbers: Array(1...plan.matchCount), keeping: [])
    }

    /// 対象の試合番号は昇順。出場枠は合計 4 × 試合数、各人の上限は試合数。
    static func generate(counts: [Card: Int], numbers: [Int], keeping: [Match], balanced: Bool = false) -> [Match] {
        guard !numbers.isEmpty else { return [] }
        precondition(counts.values.reduce(0, +) == 4 * numbers.count)
        precondition(counts.values.allSatisfy { (0...numbers.count).contains($0) })

        var lastPlayed: [Card: Int] = [:]
        var remaining = counts
        var history = History()
        var scheduled: [Int: [Card]] = [:]
        for match in keeping {
            history.record(match.players)
            scheduled[match.id] = match.players
        }

        return numbers.enumerated().map { offset, number in
            let slots = numbers.count - offset
            let before = scheduled[number - 1] ?? []
            let after = scheduled[number + 1] ?? []
            var required: [Card] = []
            var available: [Candidate] = []
            // 毎試合、同順位の候補の順番を変え、同じ4人のまとまりが固定されるのを防ぐ。
            for card in counts.keys.shuffled() {
                let left = remaining[card, default: 0]
                guard left > 0 else { continue }
                // 残り全試合に出る人を先に確保。次回も「残り回数 ≦ 残り試合数」を保証する。
                if left == slots {
                    required.append(card)
                    continue
                }
                // 今回までの理想の出場数と実績の差を使い、長い待ちや終盤への偏りを抑える。
                let target = counts[card, default: 0]
                let debt = (left * numbers.count - target * (slots - 1)) * 48 / numbers.count
                let wait = max(0, offset - (lastPlayed[card] ?? -1) - counts.count / 4)
                let consecutive = (before.contains(card) ? 1 : 0) + (after.contains(card) ? 1 : 0)
                available.append(Candidate(card: card, priority: debt + wait - 30 * consecutive))
            }
            let players: [Card]
            if balanced {
                let candidates = available + required.map { Candidate(card: $0, priority: 0) }
                players = history.balancedSelection(candidates, remaining: remaining, slots: slots)
            } else {
                players = history.select(required: required, available: available)
            }
            for player in players {
                remaining[player, default: 0] -= 1
                lastPlayed[player] = offset
            }
            history.record(players)
            scheduled[number] = players
            return Match(id: number, players: players)
        }
    }

    private struct Candidate {
        let card: Card
        let priority: Int
    }

    private struct History {
        // 全組み合わせをカード番号で参照し、内側の探索での辞書アクセスを避ける。
        private var partners = Array(repeating: 0, count: 52 * 52)
        private var opponents = Array(repeating: 0, count: 52 * 52)

        private func key(_ a: Card, _ b: Card) -> Int {
            min(a.id, b.id) * 52 + max(a.id, b.id)
        }

        mutating func record(_ players: [Card]) {
            partners[key(players[0], players[1])] += 1
            partners[key(players[2], players[3])] += 1
            for a in players.prefix(2) {
                for b in players.suffix(2) {
                    opponents[key(a, b)] += 1
                }
            }
        }

        func select(required: [Card], available: [Candidate]) -> [Card] {
            // 必須出場者がいなければ最優先の人を固定。候補を絞ることで52人でも探索量を抑える。
            let pool = available.sorted { $0.priority > $1.priority }.prefix(9)
            var best: [Card] = []
            var lowest = Int.max

            func choose(_ group: [Card], from start: Int, priority: Int) {
                let needed = 4 - group.count
                if needed > 0 {
                    for index in start...(pool.count - needed) {
                        let next = pool[index]
                        choose(group + [next.card], from: index + 1, priority: priority + next.priority)
                        if group.isEmpty { break }
                    }
                    return
                }
                let plan = pairing(group, mixed: false)
                if plan.cost - priority < lowest {
                    best = plan.players
                    lowest = plan.cost - priority
                }
            }

            choose(required, from: 0, priority: 0)
            return Bool.random() ? best : Array(best.reversed())
        }

        func balancedSelection(_ candidates: [Candidate], remaining: [Card: Int], slots: Int) -> [Card] {
            // 色ごとに出場枠の多い人を先に割り当てると、以後の色構成の選択肢を狭めない。
            let ordered = candidates.sorted {
                (remaining[$0.card, default: 0], $0.priority) > (remaining[$1.card, default: 0], $1.priority)
            }
            let red = ordered.filter(\.card.isRed)
            let black = ordered.filter { !$0.card.isRed }
            let redSlots = red.reduce(0) { $0 + remaining[$1.card, default: 0] }

            // 残りの全試合でこの色を奇数人にせざるを得ない回数の下限。
            // 総枠の奇偶に加え、最多の1人が同色の相手を得られない回数と、
            // 上位3人がそろっても4人目を得られない回数を考慮する。
            func oddGames(_ group: [Candidate], taking count: Int) -> Int? {
                guard count <= group.count else { return nil }
                var left = group.map { remaining[$0.card, default: 0] }
                for index in 0..<count { left[index] -= 1 }
                left.sort(by: >)
                let games = slots - 1
                let highest = left.first ?? 0
                guard highest <= games else { return nil }
                let total = left.reduce(0, +)
                let topThree = left.prefix(3).reduce(0, +)
                return max(total % 2, 2 * highest - total, 2 * topThree - 2 * games - total)
            }

            var best: [Card] = []
            var lowest = (Int.max, Int.max, Int.max)
            for reds in (0...4).shuffled() {
                guard let redOdd = oddGames(red, taking: reds),
                      let blackOdd = oddGames(black, taking: 4 - reds) else { continue }
                let group = red.prefix(reds) + black.prefix(4 - reds)
                let plan = pairing(group.map(\.card).shuffled(), mixed: reds == 2)
                let priority = group.reduce(0) { $0 + $1.priority }
                // 残り枠も含めて赤黒ペアを最大限組み、同条件なら重複と出番の偏りを減らす。
                let deviation = abs(reds - 2) + abs(redSlots - reds - 2 * (slots - 1))
                let score = (reds % 2 + max(redOdd, blackOdd), deviation, plan.cost - priority)
                if score < lowest {
                    lowest = score
                    best = plan.players
                }
            }
            return best
        }

        // 4人の組分けは3通り。均等モードで赤黒が2人ずつなら、両ペアとも赤黒に限定する。
        private func pairing(_ group: [Card], mixed: Bool) -> (players: [Card], cost: Int) {
            let a = group[0]
            var best: [Card] = []
            var lowest = Int.max
            for i in 1...3 {
                let b = group[i]
                if mixed && a.isRed == b.isRed { continue }
                let c = group[i % 3 + 1]
                let d = group[(i + 1) % 3 + 1]
                let sameTeam = partners[key(a, b)] + partners[key(c, d)]
                let rematches = opponents[key(a, c)] + opponents[key(a, d)]
                    + opponents[key(b, c)] + opponents[key(b, d)]
                let cost = 72 * sameTeam + 20 * rematches
                if cost < lowest {
                    best = [a, b, c, d]
                    lowest = cost
                }
            }
            return (best, lowest)
        }
    }
}
