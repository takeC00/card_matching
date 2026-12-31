import Testing
@testable import Doubles

struct BalancedScheduleTests {
    @Test(arguments: [4, 6, 8, 10, 26, 52])
    func equalLevelsAvoidUnevenMatches(players: Int) {
        let cards = Array(Card.deck.prefix(players))
        let counts = Dictionary(uniqueKeysWithValues: cards.map { ($0, 4) })
        let matches = Scheduler.generate(counts: counts, numbers: Array(1...players), keeping: [], balanced: true)
        #expect(matches.allSatisfy { match in
            match.team(.left).filter(\.isRed).count == match.team(.right).filter(\.isRed).count
        })
        #expect(matches.first?.players.filter(\.isRed).count == 2)
        #expect(matches.allSatisfy { Set($0.players).count == 4 })
        #expect(Dictionary(grouping: matches.flatMap(\.players), by: { $0 }).mapValues(\.count) == counts)
    }

    @Test func keepsExistingPairsInHistoryWhenChoosingMixedTeams() {
        let cards = Array(Card.deck.prefix(4))
        let kept = Match(id: 1, players: cards, winner: .left)
        let counts = Dictionary(uniqueKeysWithValues: cards.map { ($0, 1) })
        let matches = Scheduler.generate(counts: counts, numbers: [3], keeping: [kept], balanced: true)
        #expect(matches.map(\.id) == [3])
        let teams = [Set(matches[0].team(.left)), Set(matches[0].team(.right))]
        #expect(teams.allSatisfy { $0.filter(\.isRed).count == 1 })
        #expect(!teams.contains(Set(kept.team(.left))))
    }

    @Test func minimizesUnavoidableThreeToOneMatches() {
        let red = Card.deck.filter(\.isRed)
        let black = Card.deck.filter { !$0.isRed }
        // 赤1人が4試合中すべてに出場するが、同じ色の相手は1試合分しかいない。
        let counts = [red[0]: 4, red[1]: 1, black[0]: 4, black[1]: 4, black[2]: 3]
        let matches = Scheduler.generate(counts: counts, numbers: [2, 3, 5, 7], keeping: [], balanced: true)
        #expect(matches.map(\.id) == [2, 3, 5, 7])
        #expect(matches.filter { $0.players.filter(\.isRed).count == 1 }.count == 3)
        #expect(matches.allSatisfy { $0.team(.left).contains(where: { !$0.isRed })
                                    && $0.team(.right).contains(where: { !$0.isRed }) })
        #expect(Dictionary(grouping: matches.flatMap(\.players), by: { $0 }).mapValues(\.count) == counts)
    }
}
