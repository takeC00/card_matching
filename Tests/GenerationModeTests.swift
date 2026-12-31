import Foundation
import Testing
@testable import Doubles

struct GenerationModeTests {
    private func day(_ mode: GenerationMode, red: Int, black: Int) throws -> Session {
        let cards = Card.levelCards(beginners: red, experienced: black)
        let plan = try #require(SchedulePlan(players: Set(cards), mode: mode, perPlayer: 1))
        let matches = plan.generate(numbers: Array(1...plan.matchCount), keeping: [])
        return Session(date: .now, gamesPerPlayer: 1, participants: cards, active: Set(cards),
                       matches: matches, mode: mode)
    }

    @Test func levelCardsStartAtAceInEachColor() {
        let cards = Card.levelCards(beginners: 3, experienced: 1)
        #expect(cards.map(\.shortName) == ["♠A", "♥A", "♦A", "♥2"])
        #expect(Card.levelCards(beginners: 26, experienced: 26) == Card.deck)
    }

    @Test func separateAllowsAnEmptyLevelButNotAnUndersizedOne() throws {
        for size in 1...3 {
            for cards in [Card.levelCards(beginners: size, experienced: 4),
                          Card.levelCards(beginners: 4, experienced: size)] {
                #expect(SchedulePlan(players: Set(cards), mode: .separate, perPlayer: 1) == nil)
            }
        }
        for red in [0, 4] {
            let session = try day(.separate, red: red, black: 4 - red)
            #expect(session.matches.count == 1)
            #expect(Set(session.matches.flatMap(\.players)) == session.active)
        }
    }

    @Test func separateRoundsEachLevelUpAtCreationAndOnAddition() throws {
        var session = try day(.separate, red: 5, black: 9)
        session.setWinner(.left, for: 1)
        let addition = try #require(MatchAddition(session: session, amount: 1, unit: .perPlayer))
        #expect(addition.matchCount == 5)
        let extended = addition.applying()
        #expect(extended.matches.starts(with: session.matches))
        #expect(extended.matches.map(\.id) == Array(1...10))
        for games in [session.matches, Array(extended.matches.dropFirst(session.matches.count))] {
            #expect(games.filter { $0.players.allSatisfy(\.isRed) }.count == 2)
            #expect(games.filter { $0.players.allSatisfy { !$0.isRed } }.count == 3)
            #expect(Set(games.flatMap(\.players)) == session.active)
        }
    }

    @Test func separateSharesRepeatedSingleAdditionsBetweenLevels() throws {
        var session = try day(.separate, red: 4, black: 4)
        for _ in 0..<2 {
            let addition = try #require(MatchAddition(session: session, amount: 1, unit: .matches))
            session = addition.applying()
        }
        let added = session.matches.dropFirst(2)
        #expect(added.count == 2)
        #expect(added.allSatisfy { Set($0.players.map(\.isRed)).count == 1 })
        #expect(Set(added.flatMap(\.players)) == session.active)
    }

    @Test func balancedDistributesSpareSlotsToKeepMixedPairs() throws {
        let session = try day(.balanced, red: 5, black: 5)
        let addition = try #require(MatchAddition(session: session, amount: 1, unit: .matches))
        let extended = addition.applying()
        #expect(extended.matches.count == 4)
        for game in extended.matches {
            #expect(game.team(.left).filter(\.isRed).count == 1)
            #expect(game.team(.right).filter(\.isRed).count == 1)
        }
    }

    @Test func savedModeRoundTripsAndLegacyDataDefaultsToSimple() throws {
        var session = try day(.separate, red: 4, black: 4)
        session.date = Date(timeIntervalSinceReferenceDate: 123_456)
        session.setWinner(.right, for: 2)
        let data = try JSONEncoder().encode(session)
        #expect(try JSONDecoder().decode(Session.self, from: data) == session)
        var legacy = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacy.removeValue(forKey: "mode")
        let oldData = try JSONSerialization.data(withJSONObject: legacy)
        session.mode = .simple
        #expect(try JSONDecoder().decode(Session.self, from: oldData) == session)
    }
}
