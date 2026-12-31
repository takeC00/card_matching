import Foundation
import Testing
@testable import Doubles

@Test func scoreCorrectionAndUndo() throws {
    let cards = Array(Card.deck.prefix(5))
    let first = Match(id: 1, players: Array(cards.prefix(4)))
    let second = Match(id: 2, players: Array(cards.suffix(4)))
    var session = Session(date: Date(), gamesPerPlayer: 1, participants: cards,
                          active: Set(cards), matches: [first, second])
    #expect(session.standings.allSatisfy { $0.winRate == "—" })
    session.setWinner(.right, for: 2)
    #expect(session.firstPending == 1)
    #expect(session.setWinner(.right, for: 2) == nil)
    session.setWinner(.left, for: 1)
    #expect(session.standings.map(\.wins) == [1, 1, 0, 1, 1])
    #expect(session.standings.map(\.winRate) == ["100%", "50%", "0%", "50%", "100%"])
    let change = session.setWinner(.right, for: 1)
    let correction = try #require(change)
    #expect(session.standings.map(\.wins) == [0, 0, 1, 2, 1])
    session.undo(correction)
    let removal = session.setWinner(nil, for: 2)
    let clear = try #require(removal)
    #expect(session.completedCount == 1)
    #expect(session.standings.map(\.games) == [1, 1, 1, 1, 0])
    session.undo(clear)
    session.active.remove(cards[4])
    #expect(session.standings.map(\.wins) == [1, 1, 0, 1, 1])
    #expect(session.standings.map(\.losses) == [0, 1, 2, 1, 0])
}
