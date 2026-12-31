import Foundation

enum GenerationMode: String, CaseIterable, Codable, Sendable {
    case simple, balanced, separate
}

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
    var mode: GenerationMode = .simple

    var completedCount: Int { matches.lazy.filter { $0.winner != nil }.count }
    var firstPending: Int? { matches.first { $0.winner == nil }?.id }

    func isPaused(_ match: Match) -> Bool {
        if let pausedFrom { return match.id >= pausedFrom && match.winner == nil }
        return false
    }
}

extension Session {
    // モード選択を導入する前に作成された試合表も当日中は再開できる。
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        date = try values.decode(Date.self, forKey: .date)
        gamesPerPlayer = try values.decode(Int.self, forKey: .gamesPerPlayer)
        participants = try values.decode([Card].self, forKey: .participants)
        active = try values.decode(Set<Card>.self, forKey: .active)
        matches = try values.decode([Match].self, forKey: .matches)
        extraCounts = try values.decode([Card: Int].self, forKey: .extraCounts)
        pausedFrom = try values.decodeIfPresent(Int.self, forKey: .pausedFrom)
        joinedFrom = try values.decode([Card: Int].self, forKey: .joinedFrom)
        mode = try values.decodeIfPresent(GenerationMode.self, forKey: .mode) ?? .simple
    }
}
