import Foundation

struct Standing: Identifiable, Equatable, Sendable {
    let card: Card
    var id: Card { card }
    var wins = 0
    var losses = 0
    var games: Int { wins + losses }
    var winRate: String {
        guard games > 0 else { return "—" }
        return "\(Int((100 * Double(wins) / Double(games)).rounded()))%"
    }
}

struct ScoreEdit: Equatable {
    let matchID: Int
    let previous: Side?
    let current: Side?
}

extension Session {
    // The list of matches is the only record of wins. Corrections and undo need
    // no separate adjustments to per-player totals.
    var standings: [Standing] {
        var rows = Dictionary(uniqueKeysWithValues: participants.map { ($0, Standing(card: $0)) })
        for match in matches {
            guard let winner = match.winner else { continue }
            for (index, card) in match.players.enumerated() {
                let side: Side = index < 2 ? .left : .right
                if side == winner {
                    rows[card]?.wins += 1
                } else {
                    rows[card]?.losses += 1
                }
            }
        }
        return participants.compactMap { rows[$0] }
    }

    @discardableResult
    mutating func setWinner(_ winner: Side?, for id: Int) -> ScoreEdit? {
        guard let index = matches.firstIndex(where: { $0.id == id }),
              !isPaused(matches[index]), matches[index].winner != winner else { return nil }
        let edit = ScoreEdit(matchID: id, previous: matches[index].winner, current: winner)
        matches[index].winner = winner
        return edit
    }

    mutating func undo(_ edit: ScoreEdit) {
        guard let i = matches.firstIndex(where: { $0.id == edit.matchID }),
              matches[i].winner == edit.current else { return }
        matches[i].winner = edit.previous
    }
}
