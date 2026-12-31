import Testing
@testable import Doubles

struct SchedulerTests {
    @Test(arguments: 4...52)
    func respectsQuotas(playerCount: Int) {
        for target in [1, 4, 5] {
            let games = Scheduler.initial(playerCount: playerCount, gamesPerPlayer: target)
            let expected = (playerCount * target + 3) / 4
            #expect(games.map(\.id) == Array(1...expected))
            #expect(games.allSatisfy { $0.players.count == 4 && Set($0.players).count == 4 && $0.winner == nil })
            let appearances = Dictionary(grouping: games.flatMap(\.players), by: { $0 }).mapValues(\.count)
            #expect(appearances.keys.sorted() == Array(Card.deck.prefix(playerCount)))
            #expect(appearances.values.allSatisfy { (target...target + 1).contains($0) })
            #expect(appearances.values.filter { $0 > target }.count == 4 * expected - playerCount * target)
        }
    }

    @Test func fourPlayersRotateAllPartners() {
        let games = Scheduler.initial(playerCount: 4, gamesPerPlayer: 4)
        let pairs = games.prefix(3).flatMap { [Set($0.team(.left)), Set($0.team(.right))] }
        #expect(Set(pairs).count == 6)
    }

    @Test func givesEveryoneAFirstGameBeforeRepeating() {
        let games = Scheduler.initial(playerCount: 12, gamesPerPlayer: 4)
        #expect(Set(games.prefix(3).flatMap(\.players)).count == 12)
    }

    @Test func avoidsRepeatingKeptPairs() {
        let four = Array(Card.deck.prefix(4))
        let previous = Match(id: 4, players: four, winner: .right)
        let totals = Dictionary(uniqueKeysWithValues: four.map { ($0, 1) })
        let next = Scheduler.generate(counts: totals, numbers: [5], keeping: [previous])
        #expect(next.count == 1)
        let firstPair = Set(previous.team(.left))
        #expect(next.allSatisfy { Set($0.team(.left)) != firstPair && Set($0.team(.right)) != firstPair })
    }

    @Test func handlesUnequalQuotasAndGaps() {
        let cards = Card.deck
        let counts = [cards[0]: 5, cards[2]: 5, cards[8]: 4, cards[17]: 3, cards[28]: 2, cards[49]: 1, cards[51]: 0]
        let numbers = [5, 7, 8, 9, 10]
        let fixed = Match(id: 6, players: Array(cards.prefix(4)), winner: .left)
        let schedule = Scheduler.generate(counts: counts, numbers: numbers, keeping: [fixed])
        #expect(schedule.map(\.id) == numbers)
        #expect(schedule.allSatisfy { Set($0.players).count == 4 })
        let actual = Dictionary(grouping: schedule.flatMap(\.players), by: { $0 }).mapValues(\.count)
        #expect(actual == counts.filter { $0.value > 0 })
    }

    @Test func noRemainingGames() {
        #expect(Scheduler.generate(counts: [:], numbers: [], keeping: []).isEmpty)
    }

    @Test func maximumSchedule() {
        let matches = Scheduler.initial(playerCount: 52, gamesPerPlayer: 99)
        let counts = Dictionary(grouping: matches.flatMap(\.players), by: { $0 }).mapValues(\.count)
        #expect(matches.count == 1_287)
        #expect(matches.allSatisfy { Set($0.players).count == 4 })
        #expect(Card.deck.allSatisfy { counts[$0] == 99 })
    }
}
