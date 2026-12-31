#if os(iOS)
import XCTest
import UIKit
@testable import Doubles

final class ResultsExportTests: XCTestCase {
    @MainActor
    func testImageSizeAndPagination() throws {
        for (count, expectedPages) in [(4, 1), (10, 1), (12, 1), (13, 2), (52, 5)] {
            let cards = Array(Card.deck.prefix(count))
            var day = Session(date: .now, gamesPerPlayer: 4, participants: cards, active: Set(cards),
                              matches: Scheduler.initial(playerCount: count, gamesPerPlayer: 4))
            for match in day.matches {
                day.setWinner(.left, for: match.id)
            }
            let output = try XCTUnwrap(ResultsExport(session: day))
            XCTAssertEqual(output.images.count, expectedPages)
            let heights = output.images.map(\.size.height)
            XCTAssertLessThanOrEqual(try XCTUnwrap(heights.max()) - XCTUnwrap(heights.min()), 49.5)
            for (page, image) in output.images.enumerated() {
                XCTAssertEqual(image.cgImage?.width, 1170)
                XCTAssertGreaterThan(image.size.height, 390)
                XCTAssertLessThan(image.size.height, 1000)
                if count == 10 || count == 52 {
                    let sample = XCTAttachment(image: image)
                    sample.name = "export\(count)p\(page)"
                    sample.lifetime = .keepAlways
                    add(sample)
                }
            }
        }
    }
}
#endif
