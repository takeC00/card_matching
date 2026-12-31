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

@Test func staleUndoCannotScoreANewTeam() throws {
    let cards = Array(Card.deck.prefix(5))
    var session = Session(date: Date(), gamesPerPlayer: 4, participants: cards, active: Set(cards),
                          matches: Scheduler.initial(playerCount: 5, gamesPerPlayer: 4))
    session.setWinner(.left, for: 1)
    let removal = session.setWinner(nil, for: 1)
    let edit = try #require(removal)
    let leaving = session.matches[0].players[0]
    session = try #require(RosterChange(session: session, action: .leave, cards: [leaving], from: 1).applying())
    session.undo(edit)
    #expect(session.completedCount == 0)
}

@Test func correctingDuringPauseDoesNotLoseTheOriginalTeams() throws {
    let cards = Array(Card.deck.prefix(4))
    var session = Session(date: Date(), gamesPerPlayer: 4, participants: cards, active: Set(cards),
                          matches: Scheduler.initial(playerCount: 4, gamesPerPlayer: 4))
    session.setWinner(.right, for: 2)
    let players = session.matches[1].players
    session = try #require(RosterChange(session: session, action: .leave, cards: [cards[0]], from: 1).applying())
    session.setWinner(.left, for: 1)
    session.setWinner(.left, for: 2)
    session.setWinner(nil, for: 2)
    #expect(session.matches[0].winner == nil)
    #expect(session.matches[1].winner == .left)
    let resumed = try #require(RosterChange(session: session, action: .join, cards: [Card.deck[4]], from: 1).applying())
    #expect(resumed.matches[1].players == players)
    #expect(resumed.matches[1].winner == .left)
}
