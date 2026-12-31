import Foundation

struct SessionFile {
    var url: URL = URL.applicationSupportDirectory.appending(path: "today.json")

    func save(_ session: Session) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(session)
        try data.write(to: url, options: .atomic)
        var file = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try file.setResourceValues(values)
    }

    func load(today: Date = .now, calendar: Calendar = .current) throws -> Session? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let session = try JSONDecoder().decode(Session.self, from: Data(contentsOf: url))
        guard calendar.isDate(session.date, inSameDayAs: today) else {
            try remove()
            return nil
        }
        guard session.isValid else { throw CocoaError(.fileReadCorruptFile) }
        return session
    }

    func remove() throws {
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}

private extension Session {
    var isValid: Bool {
        let members = Set(participants)
        return (4...52).contains(participants.count)
            && participants == members.sorted()
            && members.isSubset(of: Card.deck)
            && active.isSubset(of: members)
            && !matches.isEmpty
            && matches.enumerated().allSatisfy { index, match in
                match.id == index + 1 && match.players.count == 4
                    && Set(match.players).count == 4 && Set(match.players).isSubset(of: members)
            }
    }
}
