import XCTest

final class NavigationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["UI-TESTING"]
        app.launch()
    }

    func testAppLaunchesAndShowsTabs() {
        let app = XCUIApplication()
        XCTAssertTrue(app.tabBars.buttons["Nodes"].exists)
        XCTAssertTrue(app.tabBars.buttons["Benchmark"].exists)
        XCTAssertTrue(app.tabBars.buttons["History"].exists)
    }

    func testNodesTabShowsEmptyState() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()
        XCTAssertTrue(app.staticTexts["No Exit Nodes"].exists)
    }

    func testHistoryTabShowsEmptyState() {
        let app = XCUIApplication()
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No Results"].exists)
    }

    func testBenchmarkTabShowsConfigForm() {
        let app = XCUIApplication()
        app.tabBars.buttons["Benchmark"].tap()
        XCTAssertTrue(app.buttons["Run Benchmark"].exists)
        XCTAssertTrue(app.staticTexts["Configuration"].exists)
    }

    func testAddManualNodeForm() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()

        let addButton = app.buttons["Add"]
        XCTAssertTrue(addButton.exists)
        addButton.tap()

        let manualNodeLink = app.links["Manual Node"]
        if manualNodeLink.exists {
            manualNodeLink.tap()
            XCTAssertTrue(app.navigationBars["Add Manual Node"].exists)
        }
    }

    func testSettingsButtonOpensCredentialSheet() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()

        let gear = app.buttons["settings-button"]
        XCTAssertTrue(gear.exists)
        gear.tap()

        let sheet = app.navigationBars["API Settings"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 2))
    }

    func testSettingsSheetHasTailnetField() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()
        app.buttons["settings-button"].tap()

        let tailnetField = app.textFields["Tailnet name"]
        XCTAssertTrue(tailnetField.waitForExistence(timeout: 2))
    }

    // MARK: - List interaction tests

    func testNodeListIsScrollable() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()

        let list = app.collectionViews.firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 2))
        XCTAssertTrue(list.isHittable)
    }

    func testNodeListHasImportButton() {
        let app = XCUIApplication()
        app.tabBars.buttons["Nodes"].tap()

        let importButton = app.buttons["Import"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 2))
    }
}
