import XCTest

@MainActor
final class GenerationModeUITests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launchEnvironment["DOUBLES_TEST_SESSION"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["generationMode"].waitForExistence(timeout: 8))
        return app
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func assertSupportLinks(_ app: XCUIApplication) {
        for id in ["supportLink", "privacyLink", "otherAppsLink"] {
            let link = app.descendants(matching: .any)[id].firstMatch
            XCTAssertTrue(link.waitForExistence(timeout: 3), id)
            XCTAssertTrue(link.isHittable, id)
        }
    }

    private func beginnerCount(_ team: XCUIElement) -> Int {
        let label = team.label
        let cards = label.components(separatedBy: "と")
        XCTAssertEqual(cards.count, 2, label)
        let beginners = cards.filter { $0.contains("ハート") || $0.contains("ダイヤ") }.count
        let experienced = cards.filter { $0.contains("スペード") || $0.contains("クラブ") }.count
        XCTAssertEqual(beginners + experienced, 2, label)
        return beginners
    }

    func testBalancedMode() {
        let app = launch()
        capture("modesTop")
        app.buttons["generationMode"].tap()
        XCTAssertTrue(app.buttons["mode-simple"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["mode-simple"].isSelected)
        assertSupportLinks(app)
        capture("modes")
        app.buttons["mode-balanced"].tap()
        XCTAssertTrue(app.buttons["初心者を減らす"].waitForExistence(timeout: 4))
        capture("balancedTop")
        app.buttons["checkCards"].tap()
        app.buttons["startSession"].tap()
        XCTAssertTrue(app.buttons["match1-left"].waitForExistence(timeout: 6))
        capture("balancedMatches")
        for number in 1...4 {
            XCTAssertEqual(beginnerCount(app.buttons["match\(number)-left"]), 1, "第\(number)試合")
            XCTAssertEqual(beginnerCount(app.buttons["match\(number)-right"]), 1, "第\(number)試合")
        }
    }

    func testSeparateMode() {
        let app = launch()
        app.buttons["generationMode"].tap()
        app.buttons["mode-separate"].tap()
        app.buttons["初心者を減らす"].tap()
        app.buttons["初心者を減らす"].tap()
        XCTAssertFalse(app.buttons["checkCards"].isEnabled)
        app.buttons["初心者を増やす"].tap()
        app.buttons["経験者を減らす"].tap()
        app.buttons["checkCards"].tap()
        XCTAssertTrue(app.buttons["startSession"].waitForExistence(timeout: 4))
        capture("separateDeck")
        app.buttons["startSession"].tap()
        XCTAssertTrue(app.buttons["match1-left"].waitForExistence(timeout: 6))
        capture("separateMatches")
        for number in 1...4 {
            let left = beginnerCount(app.buttons["match\(number)-left"])
            let right = beginnerCount(app.buttons["match\(number)-right"])
            XCTAssertTrue([0, 4].contains(left + right), "第\(number)試合")
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["tab-カード"].waitForExistence(timeout: 8))
        app.buttons["tab-カード"].tap()
        XCTAssertTrue(app.staticTexts["レベル別モード"].waitForExistence(timeout: 4))
        assertSupportLinks(app)
        capture("cardsHelp")
    }
}
