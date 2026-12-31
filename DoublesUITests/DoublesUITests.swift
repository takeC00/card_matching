import XCTest

@MainActor
final class DoublesUITests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launchEnvironment["DOUBLES_TEST_SESSION"] = UUID().uuidString
        app.launch()
        return app
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func tap(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.exists || button.waitForExistence(timeout: 8),
                      "ボタンが存在しません \(name)", file: file, line: line)
        button.tap()
    }

    func testSessionAndScoring() {
        let app = launch()
        tap(app, "checkCards")
        capture("deck")
        tap(app, "startSession")
        tap(app, "match1-left")
        tap(app, "match2-right")
        XCTAssertEqual(app.buttons["match1-right"].value as? String, "負け")
        XCTAssertEqual(app.buttons["match2-left"].value as? String, "負け")
        capture("matches")
        tap(app, "pending")
        XCTAssertFalse(app.buttons["match1-left"].exists)
        tap(app, "match3-right")
        XCTAssertFalse(app.buttons["match3-right"].exists)
        capture("filtered")
        tap(app, "undo")
        XCTAssertTrue(app.buttons["match3-right"].waitForExistence(timeout: 3))
        tap(app, "all")
        tap(app, "match1-right")
        tap(app, "未入力に戻す")
        let cleared = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "未入力"),
                                                object: app.buttons["match1-right"])
        wait(for: [cleared], timeout: 4)
        capture("cleared")
        tap(app, "undo")
        app.terminate()
        app.launch()
        let first = app.buttons["match1-left"]
        XCTAssertTrue(first.waitForExistence(timeout: 8))
        XCTAssertEqual(first.value as? String, "勝ち")
        XCTAssertEqual(app.buttons["match2-right"].value as? String, "勝ち")
        tap(app, "tab-結果")
        capture("results")
        tap(app, "shareResults")
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 6) ||
                      app.sheets.firstMatch.exists || app.otherElements["ActivityViewController"].exists)
        capture("share")
    }

    func testAddMatches() {
        let app = launch()
        tap(app, "checkCards")
        tap(app, "startSession")
        tap(app, "match1-left")
        let originalPair = app.buttons["match1-left"].label
        tap(app, "addMatches")
        tap(app, "追加する試合数を増やす")
        XCTAssertEqual(app.buttons["applyAddition"].label, "2試合を追加")
        XCTAssertTrue(app.staticTexts["8人が1試合"].exists)
        tap(app, "cancelAddition")
        XCTAssertTrue(app.staticTexts["1 / 10 試合入力済み"].waitForExistence(timeout: 3))

        tap(app, "addMatches")
        tap(app, "1人あたり")
        XCTAssertEqual(app.buttons["applyAddition"].label, "3試合を追加")
        XCTAssertTrue(app.staticTexts["8人が1試合、2人が2試合"].exists)
        capture("addition")
        tap(app, "applyAddition")
        let added = app.buttons["match11-right"]
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        XCTAssertTrue(added.isHittable)
        XCTAssertEqual(added.value as? String, "未入力")
        capture("extended")
        tap(app, "match11-right")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["2 / 13 試合入力済み"].waitForExistence(timeout: 6))
        XCTAssertEqual(app.buttons["match1-left"].label, originalPair)
        XCTAssertEqual(app.buttons["match1-left"].value as? String, "勝ち")
    }

    func testRosterAndReset() {
        let app = launch()
        tap(app, "checkCards")
        tap(app, "startSession")
        tap(app, "match1-left")
        tap(app, "leave")
        tap(app, "selectCard1")
        capture("change")
        tap(app, "cancelChange")
        tap(app, "leave")
        tap(app, "selectCard1")
        tap(app, "applyChange")
        tap(app, "join")
        tap(app, "selectCard10")
        tap(app, "applyChange")
        XCTAssertTrue(app.buttons["match1-left"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["match1-left"].value as? String, "勝ち")
        tap(app, "tab-カード")
        tap(app, "resetDay")
        tap(app, "消去して作り直す")
        XCTAssertTrue(app.buttons["checkCards"].waitForExistence(timeout: 4))
    }

    func testPauseAndLastMatch() {
        let app = launch()
        for _ in 0..<6 { tap(app, "参加人数を減らす") }
        for _ in 0..<3 { tap(app, "1人あたりの試合数を減らす") }
        tap(app, "checkCards")
        tap(app, "startSession")
        tap(app, "leave")
        tap(app, "selectCard0")
        tap(app, "applyChange")
        XCTAssertTrue(app.staticTexts["参加者待ち"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["addMatches"].isEnabled)
        tap(app, "join")
        tap(app, "selectCard4")
        tap(app, "applyChange")
        tap(app, "pending")
        let completion = app.staticTexts["全試合終了"]
        let showResults = app.buttons["showResults"]
        tap(app, "match1-right")
        XCTAssertTrue(completion.waitForExistence(timeout: 4))
        XCTAssertTrue(showResults.isHittable)
        capture("completed")
        tap(app, "undo")
        XCTAssertTrue(app.buttons["match1-right"].waitForExistence(timeout: 4))
        XCTAssertFalse(completion.exists)
        XCTAssertFalse(showResults.exists)
        tap(app, "match1-left")
        XCTAssertTrue(completion.waitForExistence(timeout: 4))
        tap(app, "addMatches")
        tap(app, "applyAddition")
        XCTAssertTrue(app.buttons["match2-left"].waitForExistence(timeout: 5))
        XCTAssertFalse(completion.exists)
        XCTAssertFalse(showResults.exists)
        XCTAssertFalse(app.buttons["match1-left"].exists)
        XCTAssertTrue(app.buttons["pending"].isSelected)
        capture("addedAfterCompletion")
        tap(app, "all")
        tap(app, "match2-left")
        XCTAssertTrue(completion.waitForExistence(timeout: 4))
        XCTAssertTrue(showResults.isHittable)
        capture("completedAll")
        tap(app, "showResults")
        XCTAssertTrue(app.staticTexts["本日の結果"].waitForExistence(timeout: 4))
    }
}
