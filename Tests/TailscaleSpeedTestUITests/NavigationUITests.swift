import XCTest

@MainActor
final class NavigationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAppLaunchesAndShowsTabs() {
        let app = launchApp()
        XCTAssertTrue(tabButton("Nodes", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(tabButton("Benchmark", in: app).exists)
        XCTAssertTrue(tabButton("History", in: app).exists)
    }

    func testNodesTabShowsEmptyStateAndManualAddButton() {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["No Exit Nodes"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["add-node-button"].firstMatch.exists)
    }

    func testAddManualNodeFlow() {
        let app = launchApp()
        let addButton = app.buttons["add-node-button"].firstMatch
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        XCTAssertTrue(app.navigationBars["Add Exit Node"].waitForExistence(timeout: 5))
        let nameField = app.textFields["Display Name"]
        nameField.tap()
        nameField.typeText("demo-manual")

        let idField = app.textFields["Node Identifier"]
        idField.tap()
        idField.typeText("nManualUI01")

        app.buttons["Save"].tap()
        let row = app.buttons["node-row-demo-manual"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
    }

    func testHistoryTabShowsEmptyState() {
        let app = launchApp()
        let historyTab = tabButton("History", in: app)
        XCTAssertTrue(historyTab.waitForExistence(timeout: 5))
        historyTab.tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No Results"].waitForExistence(timeout: 5))
    }

    func testBenchmarkTabShowsConfigForm() {
        let app = launchApp()
        let benchmarkTab = tabButton("Benchmark", in: app)
        XCTAssertTrue(benchmarkTab.waitForExistence(timeout: 5))
        benchmarkTab.tap()
        XCTAssertTrue(app.navigationBars["Benchmark"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Benchmark All Exit Nodes"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Configuration"].exists)
        XCTAssertTrue(app.staticTexts["Target"].exists)
    }

    func testSettingsButtonOpensSettingsWithVersionAndTailnet() {
        let app = launchApp()
        let gear = app.buttons["settings-button"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 5))
        gear.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["Tailnet name"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Version"].waitForExistence(timeout: 5))
    }

    func testDemoFixturesPopulateNodesAndHistory() {
        let app = launchApp(arguments: ["--demo-fixtures"])
        XCTAssertTrue(app.buttons["node-row-exit-north-1"].firstMatch.waitForExistence(timeout: 5))

        let historyTab = tabButton("History", in: app)
        XCTAssertTrue(historyTab.waitForExistence(timeout: 5))
        historyTab.tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Historical Summary"].waitForExistence(timeout: 5))
    }

    func testCaptureDemoScreenshots() throws {
        guard ProcessInfo.processInfo.environment["TST_CAPTURE_SCREENSHOTS"] == "1" else {
            throw XCTSkip("Set TST_CAPTURE_SCREENSHOTS=1 to capture screenshots")
        }
        let prefix = ProcessInfo.processInfo.environment["TST_SHOT_PREFIX"] ?? "shot"

        // Empty state
        let emptyApp = launchApp(arguments: ["UI-TESTING"])
        XCTAssertTrue(emptyApp.staticTexts["No Exit Nodes"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-nodes-empty", from: emptyApp)
        emptyApp.terminate()

        // Onboarding
        let onboardingApp = launchApp(arguments: ["--demo-onboarding"])
        XCTAssertTrue(onboardingApp.navigationBars["Welcome"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-onboarding", from: onboardingApp)
        onboardingApp.terminate()

        // Populated demo fixtures across all screens
        let app = launchApp(arguments: ["--demo-fixtures"])
        let northRow = app.buttons["node-row-exit-north-1"].firstMatch
        XCTAssertTrue(northRow.waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-nodes", from: app)

        // Settings sheet
        app.buttons["settings-button"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-settings", from: app)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(northRow.waitForExistence(timeout: 5))

        // Add Manual Node sheet
        app.buttons["add-node-button"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Add Exit Node"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-add-node", from: app)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(northRow.waitForExistence(timeout: 5))

        // Single Node Benchmark
        northRow.tap()
        XCTAssertTrue(app.navigationBars["exit-north-1"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-single-node", from: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // Benchmark tab + Options sheet
        tabButton("Benchmark", in: app).tap()
        XCTAssertTrue(app.navigationBars["Benchmark"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-benchmark", from: app)
        app.buttons["Benchmark All Exit Nodes"].tap()
        XCTAssertTrue(app.navigationBars["Benchmark Options"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-benchmark-options", from: app)
        app.buttons["Switch Manually"].tap()
        XCTAssertTrue(app.navigationBars["Guided Benchmark"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-guided", from: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Done"].tap()

        // History tab -> Batch Detail -> Run Detail (Swift Charts)
        tabButton("History", in: app).tap()
        XCTAssertTrue(app.staticTexts["Historical Summary"].waitForExistence(timeout: 5))
        attachScreenshot("\(prefix)-history", from: app)

        let firstBatch = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '3 nodes'")).firstMatch
        if firstBatch.waitForExistence(timeout: 3) {
            firstBatch.tap()
            XCTAssertTrue(app.navigationBars["Benchmark Run"].waitForExistence(timeout: 5))
            attachScreenshot("\(prefix)-batch-detail", from: app)

            let northDetail = app.buttons.matching(NSPredicate(format: "label CONTAINS 'exit-north-1'")).firstMatch
            if northDetail.waitForExistence(timeout: 3) {
                northDetail.tap()
                XCTAssertTrue(app.navigationBars["Run Detail"].waitForExistence(timeout: 5))
                attachScreenshot("\(prefix)-run-detail-top", from: app)
                app.swipeUp()
                attachScreenshot("\(prefix)-run-detail-charts", from: app)
                app.swipeUp()
                attachScreenshot("\(prefix)-run-detail-latency", from: app)
            }
        }
    }

    private func tabButton(_ title: String, in app: XCUIApplication) -> XCUIElement {
        let tabBarItem = app.tabBars.buttons[title].firstMatch
        if tabBarItem.exists {
            return tabBarItem
        }
        return app.buttons[title].firstMatch
    }

    private func attachScreenshot(_ name: String, from app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launchApp(arguments: [String] = ["UI-TESTING"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }
}
