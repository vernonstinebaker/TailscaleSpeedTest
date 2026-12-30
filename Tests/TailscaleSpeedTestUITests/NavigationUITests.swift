import XCTest

@MainActor
final class NavigationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAppLaunchesAndShowsTabs() {
        let app = launchApp()
        XCTAssertTrue(app.tabBars.buttons["Nodes"].exists)
        XCTAssertTrue(app.tabBars.buttons["Benchmark"].exists)
        XCTAssertTrue(app.tabBars.buttons["History"].exists)
    }

    func testNodesTabShowsEmptyStateAndManualAddButton() {
        let app = launchApp()
        app.tabBars.buttons["Nodes"].tap()
        XCTAssertTrue(app.staticTexts["No Exit Nodes"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["add-node-button"].exists)
    }

    func testAddManualNodeFlow() {
        let app = launchApp()
        app.tabBars.buttons["Nodes"].tap()
        app.buttons["add-node-button"].tap()

        XCTAssertTrue(app.navigationBars["Add Exit Node"].waitForExistence(timeout: 3))
        let nameField = app.textFields["Display Name"]
        nameField.tap()
        nameField.typeText("demo-manual")

        let idField = app.textFields["Node Identifier"]
        idField.tap()
        idField.typeText("nManualUI01")

        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["demo-manual"].waitForExistence(timeout: 3))
    }

    func testHistoryTabShowsEmptyState() {
        let app = launchApp()
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No Results"].waitForExistence(timeout: 3))
    }

    func testBenchmarkTabShowsConfigForm() {
        let app = launchApp()
        app.tabBars.buttons["Benchmark"].tap()
        XCTAssertTrue(app.buttons["Benchmark All Exit Nodes"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Configuration"].exists)
        XCTAssertTrue(app.staticTexts["Target"].exists)
    }

    func testSettingsButtonOpensSettingsWithVersionAndTailnet() {
        let app = launchApp()
        app.tabBars.buttons["Nodes"].tap()

        let gear = app.buttons["settings-button"]
        XCTAssertTrue(gear.waitForExistence(timeout: 3))
        gear.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.textFields["Tailnet name"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Version"].waitForExistence(timeout: 3))
    }

    func testDemoFixturesPopulateNodesAndHistory() {
        let app = launchApp(arguments: ["--demo-fixtures"])
        XCTAssertTrue(app.staticTexts["exit-north-1"].waitForExistence(timeout: 3))

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Historical Summary"].waitForExistence(timeout: 3))
    }

    private func launchApp(arguments: [String] = ["UI-TESTING"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }
}
