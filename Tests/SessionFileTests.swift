import Foundation
import Testing
@testable import Doubles

@Test func resumeOnlyOnSameLocalDay() throws {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    let file = SessionFile(url: dir.appending(path: "today.json"))
    defer { try? FileManager.default.removeItem(at: dir) }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
    let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31,
                                                               hour: 23, minute: 59)))
    let cards = Array(Card.deck.prefix(10))
    var session = Session(date: start, gamesPerPlayer: 4, participants: cards, active: Set(cards),
                          matches: Scheduler.initial(playerCount: 10, gamesPerPlayer: 4))
    session.setWinner(.left, for: 6)
    session.extraCounts[cards[3]] = 1
    session.joinedFrom[cards[9]] = 1
    try file.save(session)
    #expect(try file.load(today: start + 59, calendar: calendar) == session)
    #expect(try file.load(today: start + 60, calendar: calendar) == nil)
    #expect(!FileManager.default.fileExists(atPath: file.url.path))
    session.matches[0].players[0] = Card(id: 99)
    try file.save(session)
    #expect(throws: CocoaError.self) { try file.load(today: start, calendar: calendar) }
    try file.remove()
    #expect(try file.load() == nil)
}
