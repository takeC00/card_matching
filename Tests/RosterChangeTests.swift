import Foundation
import Testing
@testable import Doubles

struct RosterChangeTests {
    private let deck = Card.deck

    private func session(players: Int = 10, games: Int = 4) -> Session {
        let cards = Array(deck.prefix(players))
        return Session(
            date: Date(), gamesPerPlayer: games, participants: cards, active: Set(cards),
            matches: Scheduler.initial(playerCount: players, gamesPerPlayer: games)
        )
    }

    @Test func preservesEarlyAndCompletedMatchesWhenLeaving() throws {
        var before = session()
        for index in [0, 1, 2, 5] { before.matches[index].winner = .left }
        let leaving = before.matches[4].players[0]
        let change = RosterChange(session: before, action: .leave, cards: [leaving], from: 5)
        #expect(change.retained == [1, 2, 3, 4, 6])
        #expect(change.affected == [5, 7, 8, 9, 10])

        let after = try #require(change.applying())
        #expect(after.participants == before.participants)
        #expect(after.active == before.active.subtracting([leaving]))
        #expect(after.matches.map(\.id) == Array(1...10))
        for (original, match) in zip(before.matches, after.matches) {
            if change.retained.contains(match.id) {
                #expect(match == original)
            } else {
                #expect(!match.players.contains(leaving))
                #expect(Set(match.players).count == 4)
                #expect(match.winner == nil)
            }
        }
    }

    @Test func exitsPreferPeopleWithFewerExtraGames() throws {
        var before = session(players: 6, games: 2)
        before.extraCounts = [deck[1]: 1, deck[2]: 1, deck[3]: 1]
        let result = RosterChange(session: before, action: .leave, cards: [deck[0]], from: 1)
        let after = try #require(result.applying())
        for card in deck[1...5] {
            #expect(after.extraCounts[card] == 1)
        }
    }

    @Test func arrivalsShareRemainingGamesAndStartAtSpecifiedNumber() throws {
        let before = session(players: 8)
        let cards: Set<Card> = [deck[15], deck[11]]
        let change = RosterChange(session: before, action: .join, cards: cards, from: 5)
        let after = try #require(change.applying())
        #expect(after.participants == (before.participants + cards).sorted())
        #expect(after.matches.prefix(4) == before.matches.prefix(4))
        for card in cards {
            #expect(after.matches.filter { $0.players.contains(card) }.count == 2)
        }

        let earlierEdit = RosterChange(session: after, action: .leave, cards: [deck[0]], from: 1)
        let revised = try #require(earlierEdit.applying())
        #expect(revised.matches.prefix(4).allSatisfy { cards.isDisjoint(with: $0.players) })
        #expect(revised.matches.allSatisfy { !$0.players.contains(deck[0]) })
    }

    @Test func pauseAndResumeWithSeveralChanges() throws {
        let before = session(players: 5)
        let leave = RosterChange(session: before, action: .leave, cards: Set(deck[0...2]), from: 2)
        #expect(leave.willPause)
        let paused = try #require(leave.applying())
        #expect(paused.matches == before.matches)
        #expect(paused.pausedFrom == 2)
        #expect(!RosterChange(session: paused, action: .join, cards: [deck[1]], from: 2).isValid)
        #expect(!RosterChange(session: paused, action: .join, cards: [deck[5]], from: 3).isValid)

        let waiting = try #require(RosterChange(session: paused, action: .join, cards: [deck[5]], from: 2).applying())
        #expect(waiting.pausedFrom == 2)
        let result = try #require(RosterChange(session: waiting, action: .join, cards: [deck[6]], from: 2).applying())
        #expect(result.pausedFrom == nil)
        #expect(result.matches.first == before.matches.first)
        #expect(result.active == Set(deck[3...6]))
        #expect(result.matches.dropFirst().allSatisfy { Set($0.players) == result.active })
    }

    @Test func repeatedJoinsDoNotReserveSlotsAgainForPreviousArrivals() throws {
        var current = session(players: 4, games: 1)
        for start in [4, 8, 12] {
            let group = Set(deck[start..<(start + 4)])
            let change = RosterChange(session: current, action: .join, cards: group, from: 1)
            current = try #require(change.applying())
            #expect(Set(current.matches[0].players) == group)
        }
    }

    @Test func invalidChangesDoNotApply() {
        var before = session()
        before.matches[9].winner = .right
        #expect(RosterChange(session: before, action: .join, cards: [deck[0]], from: 1).applying() == nil)
        #expect(RosterChange(session: before, action: .join, cards: [deck[11]], from: 10).applying() == nil)
        #expect(RosterChange(session: before, action: .leave, cards: [], from: 1).applying() == nil)
        #expect(RosterChange(session: before, action: .leave, cards: [deck[11]], from: 1).applying() == nil)
        #expect(RosterChange(session: before, action: .leave, cards: [deck[3]], from: 0).applying() == nil)
        #expect(RosterChange(session: before, action: .join, cards: Set(deck[12...16]), from: 9).applying() == nil)
    }
}
