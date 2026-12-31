import Foundation
import Testing
@testable import Doubles

struct MatchAdditionTests {
    private func session(players: Int = 8) -> Session {
        let cards = Array(Card.deck.prefix(players))
        return Session(date: .now, gamesPerPlayer: 1, participants: cards, active: Set(cards),
                       matches: Scheduler.initial(playerCount: players, gamesPerPlayer: 1))
    }

    @Test func addsOnlyAtTheEndAndRotatesExtraSlots() throws {
        var before = session()
        before.setWinner(.right, for: 2)
        let addition = try #require(MatchAddition(session: before, amount: 1, unit: .matches))
        let after = addition.applying()
        #expect(after.matches.map(\.id) == [1, 2, 3])
        #expect(after.matches.starts(with: before.matches))
        #expect(after.standings == before.standings)
        #expect(after.matches[2].winner == nil)
        // 全員の予定が1試合なので、先に出番のあった4人を優先する。
        #expect(Set(after.matches[2].players) == Set(before.matches[0].players))
        let next = try #require(MatchAddition(session: after, amount: 1, unit: .matches))
        #expect(Set(next.applying().matches[3].players) == Set(before.matches[1].players))
    }

    @Test func roundsUpForActivePlayersOnly() throws {
        let original = session()
        let leaving = Set(original.participants.prefix(3))
        let change = RosterChange(session: original, action: .leave, cards: leaving, from: 1)
        let before = try #require(change.applying())
        let addition = try #require(MatchAddition(session: before, amount: 2, unit: .perPlayer))
        #expect(addition.matchCount == 3)
        let added = addition.applying().matches.dropFirst(before.matches.count)
        #expect(added.map(\.id) == [3, 4, 5])
        #expect(added.allSatisfy { $0.winner == nil && $0.players.count == 4 && Set($0.players).count == 4 })
        let counts = Dictionary(grouping: added.flatMap(\.players), by: { $0 }).mapValues(\.count)
        #expect(Set(counts.keys) == before.active)
        #expect(counts.values.sorted() == [2, 2, 2, 3, 3])
    }

    @Test func extendsCompletedDayAndKeepsPartnerHistoryAfterReload() throws {
        var before = session(players: 4)
        before.setWinner(.left, for: 1)
        #expect(before.canAddMatches)
        let first = try #require(MatchAddition(session: before, amount: 1, unit: .matches))
        let extended = first.applying()
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = SessionFile(url: directory.appending(path: "today.json"))
        try file.save(extended)
        let loaded = try #require(try file.load(today: before.date))
        #expect(loaded == extended)
        let next = try #require(MatchAddition(session: loaded, amount: 1, unit: .matches))
        let updated = next.applying()
        #expect(updated.matches.starts(with: loaded.matches))
        #expect(updated.firstPending == 2)
        let pairs = updated.matches.flatMap { [Set($0.team(.left)), Set($0.team(.right))] }
        #expect(Set(pairs).count == 6)
    }

    @Test func rejectsInvalidAmountsAndUnavailableRosters() {
        var day = session()
        for unit in [MatchAddition.Unit.matches, .perPlayer] {
            #expect(MatchAddition(session: day, amount: 0, unit: unit) == nil)
            #expect(MatchAddition(session: day, amount: 99, unit: unit) != nil)
            #expect(MatchAddition(session: day, amount: 100, unit: unit) == nil)
        }
        day.pausedFrom = 2
        #expect(!day.canAddMatches)
        #expect(MatchAddition(session: day, amount: 1, unit: .matches) == nil)
        day.pausedFrom = nil
        day.active = Set(day.participants.prefix(3))
        #expect(!day.canAddMatches)
        #expect(MatchAddition(session: day, amount: 1, unit: .perPlayer) == nil)
    }
}
