import Foundation
import Testing
@testable import Doubles

struct LevelRosterTests {
    private let red = Card.deck.filter(\.isRed)
    private let black = Card.deck.filter { !$0.isRed }

    private func separateSession() -> Session {
        let cards = Array(Card.deck.prefix(8))
        let games = (1...6).map { id in
            Match(id: id, players: Array((id.isMultiple(of: 2) ? black : red).prefix(4)))
        }
        return Session(date: .now, gamesPerPlayer: 3, participants: cards, active: Set(cards),
                       matches: games, mode: .separate)
    }

    @Test func separatePausesUntilTheMissingColorIsReady() throws {
        var day = separateSession()
        day.setWinner(.left, for: 5)
        let paused = try #require(RosterChange(session: day, action: .leave, cards: [red[0]], from: 2).applying())
        #expect(paused.pausedFrom == 2)
        #expect(paused.matches == day.matches)
        let waiting = try #require(RosterChange(session: paused, action: .join, cards: [black[4]], from: 2).applying())
        #expect(waiting.pausedFrom == 2)
        let resumed = try #require(RosterChange(session: waiting, action: .join, cards: [red[4]], from: 2).applying())
        #expect(resumed.mode == .separate)
        #expect(resumed.pausedFrom == nil)
        #expect(resumed.matches[0] == day.matches[0])
        #expect(resumed.matches[4] == day.matches[4])
        let changed = resumed.matches.dropFirst().filter { $0.winner == nil }
        #expect(changed.count == 4)
        #expect(changed.allSatisfy { Set($0.players.map(\.isRed)).count == 1 })
        #expect(changed.allSatisfy { Set($0.players).isSubset(of: resumed.active) })
        #expect(Set([red[4], black[4]]).isSubset(of: changed.flatMap(\.players)))
    }

    @Test func earlierEditKeepsJoinBoundaryAndOneLevelCanContinueAlone() throws {
        let day = separateSession()
        let joined = try #require(RosterChange(session: day, action: .join, cards: [red[4]], from: 4).applying())
        let left = try #require(RosterChange(session: joined, action: .leave, cards: Set(black.prefix(4)), from: 1).applying())
        #expect(left.pausedFrom == nil)
        #expect(left.matches.prefix(3).allSatisfy { !$0.players.contains(red[4]) })
        #expect(left.matches.allSatisfy { $0.players.allSatisfy(\.isRed) })
    }

    @Test func separateRejectsUnfillableSlots() {
        var day = separateSession()
        #expect(!RosterChange(session: day, action: .join, cards: [red[4], black[4]], from: 6).isValid)
        day.participants = (red + black.prefix(4)).sorted()
        #expect(!RosterChange(session: day, action: .leave, cards: [red[0]], from: 1).isValid)
    }

    @Test func balancedKeepsMixedPairsWhenOnlyTwoOfEachColorRemain() throws {
        let cards = Array(Card.deck.prefix(5))
        let day = Session(date: .now, gamesPerPlayer: 4, participants: cards, active: Set(cards),
                          matches: Scheduler.initial(playerCount: 5, gamesPerPlayer: 4), mode: .balanced)
        let left = try #require(RosterChange(session: day, action: .leave, cards: [cards[4]], from: 1).applying())
        #expect(left.mode == .balanced)
        for game in left.matches {
            #expect(game.team(.left).filter(\.isRed).count == 1)
            #expect(game.team(.right).filter(\.isRed).count == 1)
        }
    }
}
