import XCTest

@MainActor
final class LinkCaptureUITests: XCTestCase {
    private func launch(arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["--linkstow-ui-testing"] + arguments
        app.launch()
        return app
    }

    private func waitForLabel(_ label: String, on element: XCUIElement) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        let result = XCTWaiter.wait(for: [expectation], timeout: 12)
        let labelFound = element.exists ? element.label : "(not found)"
        XCTAssertEqual(result, .completed, "Expected \(label), found \(labelFound)")
    }

    private func search(_ input: String, in app: XCUIApplication) {
        let field = app.textFields["capture-url"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap()
        field.typeText(input)
        let action = app.buttons["capture-action"]
        waitForLabel("Search", on: action)
        action.tap()
    }

    private func openOfflineEditor(in app: XCUIApplication) {
        let action = app.buttons["capture-action"]
        waitForLabel("Add Link Without Preview", on: action)
        action.tap()
        XCTAssertTrue(app.navigationBars["New Link"].waitForExistence(timeout: 8))
    }

    private func saveEditor(in app: XCUIApplication, title: String = "New Link") {
        app.navigationBars[title].buttons["Save"].tap()
        XCTAssertTrue(app.buttons["saved-link-row"].firstMatch.waitForExistence(timeout: 8))
    }

    func testOfflineCaptureCanBeCancelledThenSaved() {
        let app = launch()
        search("example.com", in: app)
        openOfflineEditor(in: app)
        XCTAssertEqual(app.textFields["link-editor-title"].value as? String, "example.com")
        app.navigationBars["New Link"].buttons["Cancel"].tap()
        waitForLabel("Paste", on: app.buttons["capture-action"])
        XCTAssertFalse(app.buttons["saved-link-row"].firstMatch.exists)

        search("example.com", in: app)
        openOfflineEditor(in: app)
        saveEditor(in: app)
    }

    func testClearingSlowLookupAllowsAnotherLinkToBeSaved() {
        let app = launch()
        search("slow.example.com", in: app)
        let action = app.buttons["capture-action"]
        waitForLabel("Looking up link…", on: action)
        XCTAssertFalse(action.isEnabled)
        app.buttons["capture-clear"].tap()
        waitForLabel("Paste", on: action)
        search("example.org", in: app)
        openOfflineEditor(in: app)
        XCTAssertEqual(app.textFields["link-editor-title"].value as? String, "example.org")
        saveEditor(in: app)
    }

    func testEditAndDeleteConfirmation() {
        let app = launch()
        search("example.com", in: app)
        openOfflineEditor(in: app)
        saveEditor(in: app)

        let row = app.buttons["saved-link-row"].firstMatch
        row.swipeLeft()
        let edit = app.buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(app.navigationBars["Edit Link"].waitForExistence(timeout: 8))
        let title = app.textFields["link-editor-title"]
        app.buttons["link-editor-clear-title"].tap()
        title.tap()
        title.typeText("Updated link")
        saveEditor(in: app, title: "Edit Link")
        let renamed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "Updated link"), object: row)
        XCTAssertEqual(XCTWaiter.wait(for: [renamed], timeout: 5), .completed)

        row.swipeRight()
        app.buttons["Delete"].tap()
        let alert = app.alerts["Delete Link"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(row.exists)

        row.swipeRight()
        app.buttons["Delete"].tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Delete"].tap()
        let removed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: row)
        XCTAssertEqual(XCTWaiter.wait(for: [removed], timeout: 8), .completed)
    }

    func testGroupCapsulePaddingCanToggleTheLibraryFilter() {
        let app = launch(arguments: ["--linkstow-seed-group-filter"])
        let bubble = app.buttons.matching(identifier: "library-group-filter").firstMatch
        let rows = app.buttons.matching(identifier: "saved-link-row")
        let reading = rows.matching(NSPredicate(format: "label CONTAINS %@", "Reading link")).firstMatch
        let other = rows.matching(NSPredicate(format: "label CONTAINS %@", "Other link")).firstMatch

        XCTAssertTrue(bubble.waitForExistence(timeout: 10))
        XCTAssertTrue(reading.waitForExistence(timeout: 10))
        XCTAssertTrue(other.waitForExistence(timeout: 10))

        // This coordinate is on the leading horizontal padding, outside the icon and title.
        bubble.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .withOffset(CGVector(dx: 6, dy: 0)).tap()
        let removed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: other)
        XCTAssertEqual(XCTWaiter.wait(for: [removed], timeout: 8), .completed)
        XCTAssertTrue(reading.exists)

        bubble.tap()
        XCTAssertTrue(other.waitForExistence(timeout: 8))
        XCTAssertTrue(reading.exists)
    }

    func testNonLinkTextNeverOpensEditor() {
        let app = launch()
        search("two words", in: app)
        XCTAssertTrue(app.staticTexts["capture-error"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["New Link"].exists)
    }
}
