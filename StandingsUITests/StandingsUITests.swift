import XCTest

final class StandingsUITests: XCTestCase {
    @MainActor
    func testTableCellsExposeColumnAndValueLabels() {
        let app = XCUIApplication()
        app.launch()

        let position = app.staticTexts["table.cell.row.1.column.0"]
        let points = app.staticTexts["table.cell.row.1.column.9"]
        XCTAssertTrue(position.waitForExistence(timeout: 8))
        XCTAssertEqual(position.label, "Position: 1")
        XCTAssertEqual(points.label, "Pts: 60")
        XCTAssertTrue(app.staticTexts["table.header.column.9"].exists)
    }

    @MainActor
    func testAccessibilityTextSizeExpandsTableRows() {
        let app = XCUIApplication()
        app.launchArguments += [
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        let position = app.staticTexts["table.cell.row.1.column.0"]
        XCTAssertTrue(position.waitForExistence(timeout: 8))
        XCTAssertGreaterThan(position.frame.height, 44)
    }

    @MainActor
    func testAbbreviationLegendExpandsAndCollapsesOverTheTable() {
        let app = XCUIApplication()
        app.launch()

        let title = app.staticTexts["standings.title"]
        let toggle = app.buttons["abbreviationLegend.toggle"]
        let body = app.scrollViews["table.body.scroll"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "Standings")
        XCTAssertTrue(toggle.exists)
        XCTAssertEqual(toggle.label, "Show abbreviation meanings")
        XCTAssertTrue(body.exists)
        XCTAssertLessThan(toggle.frame.width, app.windows.firstMatch.frame.width * 0.9)

        let bodyFrameBeforeExpansion = body.frame
        toggle.tap()

        XCTAssertLessThanOrEqual(toggle.frame.width, app.windows.firstMatch.frame.width * 0.9)
        XCTAssertEqual(toggle.label, "Hide abbreviation meanings")
        XCTAssertEqual(body.frame.minY, bodyFrameBeforeExpansion.minY, accuracy: 1)
        XCTAssertLessThan(body.frame.height, bodyFrameBeforeExpansion.height)

        let expectedEntries = [
            ("MP", "Matches Played"),
            ("W", "Wins"),
            ("D", "Draws"),
            ("L", "Losses"),
            ("GS", "Goals Scored"),
            ("GA", "Goals Against"),
            ("GD", "Goal Difference"),
            ("Pts", "Points")
        ]
        for (abbreviation, meaning) in expectedEntries {
            let entry = app.descendants(matching: .any)
                .matching(identifier: "abbreviationLegend.entry.\(abbreviation)")
                .firstMatch
            XCTAssertTrue(entry.waitForExistence(timeout: 2))
            XCTAssertTrue(entry.label.contains(meaning))
        }

        let lastFive = app.descendants(matching: .any)
            .matching(identifier: "abbreviationLegend.entry.Last5")
            .firstMatch
        XCTAssertTrue(lastFive.exists)
        XCTAssertTrue(lastFive.label.contains("W = Win"))
        XCTAssertTrue(lastFive.label.contains("D = Draw"))
        XCTAssertTrue(lastFive.label.contains("L = Loss"))

        toggle.tap()
        XCTAssertEqual(toggle.label, "Show abbreviation meanings")
        XCTAssertFalse(lastFive.exists)

        let headerLast5 = app.staticTexts["table.header.column.10"]
        let bodyLast5 = app.descendants(matching: .any)
            .matching(identifier: "table.cell.row.1.column.10")
            .firstMatch
        XCTAssertTrue(headerLast5.exists)
        XCTAssertTrue(bodyLast5.exists)
        XCTAssertEqual(bodyLast5.label, "Last 5: W W W D W")
        XCTAssertEqual(bodyLast5.value as? String, "Win, Win, Win, Draw, Win")
        let headerFrameBeforeScroll = headerLast5.frame
        let bodyFrameBeforeScroll = bodyLast5.frame
        let horizontalScrollingIsNeeded = headerFrameBeforeScroll.maxX > body.frame.maxX
        body.swipeLeft()
        let headerDelta = headerLast5.frame.minX - headerFrameBeforeScroll.minX
        let bodyDelta = bodyLast5.frame.minX - bodyFrameBeforeScroll.minX
        XCTAssertEqual(headerDelta, bodyDelta, accuracy: 2)
        if horizontalScrollingIsNeeded {
            XCTAssertLessThan(headerDelta, 0)
        } else {
            XCTAssertEqual(headerDelta, 0, accuracy: 2)
        }
    }

    @MainActor
    func testHorizontalAndVerticalScrollStaySynchronized() {
        let app = XCUIApplication()
        app.launch()

        let body = app.scrollViews["table.body.scroll"]
        let frozenPosition = app.staticTexts["table.cell.row.1.column.0"]
        let headerLast5 = app.staticTexts["table.header.column.10"]
        let bodyLast5 = app.descendants(matching: .any)
            .matching(identifier: "table.cell.row.1.column.10")
            .firstMatch

        XCTAssertTrue(body.waitForExistence(timeout: 8))
        XCTAssertTrue(frozenPosition.waitForExistence(timeout: 2))
        XCTAssertTrue(headerLast5.exists)
        XCTAssertTrue(bodyLast5.exists)

        let frozenFrameBeforeHorizontalScroll = frozenPosition.frame
        let headerFrameBeforeHorizontalScroll = headerLast5.frame
        let bodyFrameBeforeHorizontalScroll = bodyLast5.frame
        let horizontalScrollingIsNeeded = headerFrameBeforeHorizontalScroll.maxX > body.frame.maxX
        body.swipeLeft()

        let frozenFrameAfterHorizontalScroll = frozenPosition.frame
        let headerFrameAfterHorizontalScroll = headerLast5.frame
        let bodyFrameAfterHorizontalScroll = bodyLast5.frame
        let headerHorizontalDelta = headerFrameAfterHorizontalScroll.minX - headerFrameBeforeHorizontalScroll.minX
        let bodyHorizontalDelta = bodyFrameAfterHorizontalScroll.minX - bodyFrameBeforeHorizontalScroll.minX

        XCTAssertEqual(headerHorizontalDelta, bodyHorizontalDelta, accuracy: 2)
        XCTAssertEqual(frozenFrameBeforeHorizontalScroll.minX, frozenFrameAfterHorizontalScroll.minX, accuracy: 2)
        if horizontalScrollingIsNeeded {
            XCTAssertLessThan(headerHorizontalDelta, 0)
        } else {
            XCTAssertEqual(headerHorizontalDelta, 0, accuracy: 2)
        }

        let frozenLastRow = app.staticTexts["table.cell.row.20.column.0"]
        let bodyLastRow = app.staticTexts["table.cell.row.20.column.9"]
        XCTAssertTrue(frozenLastRow.exists)
        XCTAssertTrue(bodyLastRow.exists)
        let frozenFrameBeforeVerticalScroll = frozenLastRow.frame
        let bodyFrameBeforeVerticalScroll = bodyLastRow.frame
        let verticalScrollingIsNeeded = frozenFrameBeforeVerticalScroll.maxY > body.frame.maxY
        body.swipeUp()

        let frozenVerticalDelta = frozenLastRow.frame.minY - frozenFrameBeforeVerticalScroll.minY
        let bodyVerticalDelta = bodyLastRow.frame.minY - bodyFrameBeforeVerticalScroll.minY
        XCTAssertEqual(frozenVerticalDelta, bodyVerticalDelta, accuracy: 2)
        if verticalScrollingIsNeeded {
            XCTAssertLessThan(frozenVerticalDelta, 0)
        } else {
            XCTAssertEqual(frozenVerticalDelta, 0, accuracy: 2)
        }
    }
}
