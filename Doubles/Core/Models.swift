import Foundation

struct Card: Hashable, Comparable, Identifiable, Codable, Sendable {
    let id: Int

    static let deck = (0..<52).map(Card.init(id:))
    static func < (lhs: Card, rhs: Card) -> Bool { lhs.id < rhs.id }

    var suit: String { ["♠", "♥", "♣", "♦"][id % 4] }
    var isRed: Bool { id % 2 == 1 }
    var rank: String { ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][id / 4] }
    var shortName: String { suit + rank }
    var spokenName: String { ["スペード", "ハート", "クラブ", "ダイヤ"][id % 4] + "の" + rank }
}

enum Side: String, Codable, Sendable {
    case left, right
}

struct Match: Identifiable, Equatable, Codable, Sendable {
    var id: Int
    var players: [Card]
    var winner: Side?

    func team(_ side: Side) -> [Card] {
        side == .left ? Array(players.prefix(2)) : Array(players.suffix(2))
    }
}

struct Session: Equatable, Codable, Sendable {
    var date: Date
    var gamesPerPlayer: Int
    var participants: [Card]
    var active: Set<Card>
    var matches: [Match]
    var extraCounts: [Card: Int] = [:]
    var pausedFrom: Int?
    var joinedFrom: [Card: Int] = [:]

    var completedCount: Int { matches.lazy.filter { $0.winner != nil }.count }
    var firstPending: Int? { matches.first { $0.winner == nil }?.id }

    func isPaused(_ match: Match) -> Bool {
        if let pausedFrom { return match.id >= pausedFrom && match.winner == nil }
        return false
    }
}
