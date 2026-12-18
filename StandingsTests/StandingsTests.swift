import ComposableArchitecture
import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Standings

@MainActor
struct StandingsTests {
    @Test
    func bundledJSONDecodesAndMapsRowsByPosition() throws {
        let document = try StandingsDocument.load()
        let unsortedDocument = StandingsDocument(
            header: document.header,
            body: Array(document.body.reversed())
        )
        let data = unsortedDocument.presentationData

        #expect(document.body.count == 20)
        #expect(Set(document.body.flatMap(\.last5).map(\.rawValue)) == [-1, 0, 1])
        #expect(data.columns.map(\.title) == ["", "Club", "MP", "W", "D", "L", "GS", "GA", "GD", "Pts", "Last 5"])
        #expect(data.columns.filter(\.emphasizesValue).map(\.title) == ["Pts"])
        #expect(StandingsPresentationData.mock.columns.filter(\.emphasizesValue).map(\.id) == [9])
        #expect(data.rows.map(\.id) == Array(1...20))
        #expect(data.rows[0].cells[10] == "W W W D W")
        #expect(data.rows[0].last5Results == [.win, .win, .win, .draw, .win])
        #expect(data.rows[2].cells[10] == "D W L W L")
        #expect(data.rows[2].last5Results == [.draw, .win, .loss, .win, .loss])
        #expect(MatchResult.win.symbolName == "checkmark")
        #expect(MatchResult.draw.symbolName == "minus")
        #expect(MatchResult.loss.symbolName == "xmark")
    }

    @Test
    func loadRejectsNonSequentialColumnIdentifiers() async {
        let data = StandingsPresentationData(
            columns: [
                StandingsColumn(id: 1, widthRole: .position, title: "")
            ],
            rows: [
                StandingRow(id: 1, cells: ["1"])
            ]
        )
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        }

        await store.send(.loadResponse(.success(data))) {
            $0.loadState = .failed("Table columns have invalid identifiers.")
        }
    }

    @Test
    func loadRejectsRowsWithMismatchedCellCounts() async {
        let data = StandingsPresentationData(
            columns: [
                StandingsColumn(id: 0, widthRole: .position, title: ""),
                StandingsColumn(id: 1, widthRole: .club, title: "Club")
            ],
            rows: [
                StandingRow(id: 1, cells: ["1"])
            ]
        )
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        }

        await store.send(.loadResponse(.success(data))) {
            $0.loadState = .failed("Table row 1 has an invalid number of values.")
        }
    }

    @Test
    func loadRejectsDuplicateRowIdentifiers() async {
        let data = StandingsPresentationData(
            columns: [
                StandingsColumn(id: 0, widthRole: .position, title: "")
            ],
            rows: [
                StandingRow(id: 1, cells: ["1"]),
                StandingRow(id: 1, cells: ["2"])
            ]
        )
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        }

        await store.send(.loadResponse(.success(data))) {
            $0.loadState = .failed("Table rows have duplicate identifiers.")
        }
    }

    @Test
    func columnWidthsFollowTheirSeparateSizingRules() {
        let columns = [
            StandingsColumn(id: 0, widthRole: .position, title: ""),
            StandingsColumn(id: 1, widthRole: .club, title: "Club"),
            StandingsColumn(id: 2, widthRole: .common, title: "MP"),
            StandingsColumn(id: 3, widthRole: .last5, title: "A deliberately long Last 5 header"),
        ]
        let rows = [
            StandingRow(
                id: 1,
                cells: ["1", "A very long club name", "123456789", "W D L W D"]
            )
        ]
        let bodyFont = UIFont.systemFont(ofSize: 12)
        let headerFont = UIFont.boldSystemFont(ofSize: 12)
        let widths = StandingsColumnWidths.measure(
            columns: columns,
            rows: rows,
            bodyFont: bodyFont,
            headerFont: headerFont,
            rowHeight: StandingsLayout.rowHeight
        )

        let expectedPositionWidth = (10...99)
            .map { ($0.description as NSString).size(withAttributes: [.font: bodyFont]).width }
            .max() ?? 0
        let expectedCommonHeaderWidth = max(
            StandingsLayout.minimumColumnWidth,
            ceil(
                ("MP" as NSString).size(withAttributes: [.font: headerFont]).width
                    + StandingsLayout.columnHorizontalPadding
            )
        )
        let expectedCommonValueWidth = max(
            StandingsLayout.minimumColumnWidth,
            ceil(
                ("123456789" as NSString).size(withAttributes: [.font: bodyFont]).width
                    + StandingsLayout.columnHorizontalPadding
            )
        )
        let expectedCommonWidth = max(expectedCommonHeaderWidth, expectedCommonValueWidth)
        let expectedLast5HeaderWidth = max(
            StandingsLayout.minimumColumnWidth,
            ceil(
                ("A deliberately long Last 5 header" as NSString)
                    .size(withAttributes: [.font: headerFont]).width
                    + StandingsLayout.columnHorizontalPadding
            )
        )

        #expect(widths.position == max(
            StandingsLayout.minimumColumnWidth,
            ceil(expectedPositionWidth + StandingsLayout.columnHorizontalPadding)
        ))
        #expect(widths.club > widths.common)
        #expect(widths.common == expectedCommonWidth)
        #expect(widths.last5 == max(
            expectedLast5HeaderWidth,
            StandingsLayout.last5ColumnWidth(rowHeight: StandingsLayout.rowHeight)
        ))
        #expect(
            StandingsLayout.last5ColumnWidth(rowHeight: 88)
                > StandingsLayout.last5ColumnWidth(rowHeight: StandingsLayout.rowHeight)
        )
        #expect(widths.last5 > widths.common)
    }

    @Test
    func loadSucceeds() async {
        let data = StandingsPresentationData.mock
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        } withDependencies: {
            $0.standingsClient.fetch = { data }
        }

        await store.send(.load) {
            $0.loadState = .loading
        }
        await store.receive(.loadResponse(.success(data))) {
            $0.columns = data.columns
            $0.rows = data.rows
            $0.loadState = .loaded
        }
    }

    @Test
    func loadFails() async {
        let message = "Mock table data failure"
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        } withDependencies: {
            $0.standingsClient.fetch = { throw StandingsDataLoadError(message: message) }
        }

        await store.send(.load) {
            $0.loadState = .loading
        }
        await store.receive(.loadResponse(.failure(.init(message: message)))) {
            $0.loadState = .failed(message)
        }
    }

    @Test
    func loadCanBeRetriedAfterFailure() async {
        let data = StandingsPresentationData.mock
        let fetchSequence = StandingsDataFetchSequence(data: data)
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        } withDependencies: {
            $0.standingsClient.fetch = { try await fetchSequence.fetch() }
        }

        await store.send(.load) {
            $0.loadState = .loading
        }
        await store.receive(.loadResponse(.failure(.init(message: "Temporary table data failure")))) {
            $0.loadState = .failed("Temporary table data failure")
        }
        await store.send(.load) {
            $0.loadState = .loading
        }
        await store.receive(.loadResponse(.success(data))) {
            $0.columns = data.columns
            $0.rows = data.rows
            $0.loadState = .loaded
        }
    }

    @Test
    func dragClampsToTableBoundsAndAdaptsToViewport() async {
        let store = TestStore(initialState: loadedState()) {
            StandingsFeature()
        }
        let initialViewport = CGSize(width: 390, height: 844)

        await store.send(.viewportSizeChanged(initialViewport)) {
            $0.viewportSize = initialViewport
        }

        await store.send(.dragChanged(translation: CGSize(width: -1_000, height: -1_000))) {
            $0.dragStartOffset = .zero
            $0.scrollOffset = CGPoint(x: 820, y: 80)
        }

        await store.send(.dragEnded) {
            $0.dragStartOffset = nil
        }

        await store.send(.dragChanged(translation: CGSize(width: 100, height: 100))) {
            $0.dragStartOffset = CGPoint(x: 820, y: 80)
            $0.scrollOffset = CGPoint(x: 720, y: 0)
        }

        await store.send(.dragEnded) {
            $0.dragStartOffset = nil
        }

        let largerViewport = CGSize(width: 1_200, height: 1_000)
        await store.send(.viewportSizeChanged(largerViewport)) {
            $0.viewportSize = largerViewport
            $0.scrollOffset = CGPoint(x: 10, y: 0)
        }
    }

    @Test
    func dragClampsAtZeroFromAnExistingOffset() async {
        let store = TestStore(initialState: loadedState()) {
            StandingsFeature()
        }
        let viewport = CGSize(width: 390, height: 844)

        await store.send(.viewportSizeChanged(viewport)) {
            $0.viewportSize = viewport
        }

        await store.send(.dragChanged(translation: CGSize(width: -400, height: -80))) {
            $0.dragStartOffset = .zero
            $0.scrollOffset = CGPoint(x: 400, y: 80)
        }

        await store.send(.dragEnded) {
            $0.dragStartOffset = nil
        }

        await store.send(.dragChanged(translation: CGSize(width: 1_000, height: 1_000))) {
            $0.dragStartOffset = CGPoint(x: 400, y: 80)
            $0.scrollOffset = .zero
        }

        await store.send(.dragEnded) {
            $0.dragStartOffset = nil
        }
    }

    @Test
    func scrollBoundsUseLoadedDimensionsAndColumnWidth() async {
        let data = StandingsPresentationData(
            columns: [
                StandingsColumn(id: 0, widthRole: .position, title: ""),
                StandingsColumn(id: 1, widthRole: .club, title: "Club"),
                StandingsColumn(id: 2, widthRole: .common, title: "Third"),
                StandingsColumn(id: 3, widthRole: .last5, title: "Last 5"),
            ],
            rows: [
                StandingRow(id: 0, cells: ["1", "2", "3", "4"]),
                StandingRow(id: 1, cells: ["5", "6", "7", "8"]),
            ]
        )
        let store = TestStore(initialState: StandingsFeature.State()) {
            StandingsFeature()
        } withDependencies: {
            $0.standingsClient.fetch = { data }
        }

        await store.send(.load) {
            $0.loadState = .loading
        }
        await store.receive(.loadResponse(.success(data))) {
            $0.columns = data.columns
            $0.rows = data.rows
            $0.loadState = .loaded
        }
        let columnWidths = StandingsColumnWidths(position: 44, club: 120, common: 80, last5: 100)
        await store.send(.columnWidthsChanged(columnWidths)) {
            $0.columnWidths = columnWidths
        }
        await store.send(.viewportSizeChanged(CGSize(width: 230, height: 80))) {
            $0.viewportSize = CGSize(width: 230, height: 80)
        }
        await store.send(.rowHeightChanged(60)) {
            $0.rowHeight = 60
        }
        await store.send(.dragChanged(translation: CGSize(width: -1_000, height: -1_000))) {
            $0.dragStartOffset = .zero
            $0.scrollOffset = CGPoint(x: 114, y: 100)
        }
        await store.send(.dragEnded) {
            $0.dragStartOffset = nil
        }
    }

    private func loadedState() -> StandingsFeature.State {
        var state = StandingsFeature.State()
        let data = StandingsPresentationData.mock
        state.columns = data.columns
        state.rows = data.rows
        state.loadState = .loaded
        return state
    }
}

private actor StandingsDataFetchSequence {
    private let data: StandingsPresentationData
    private var attempts = 0

    init(data: StandingsPresentationData) {
        self.data = data
    }

    func fetch() throws -> StandingsPresentationData {
        attempts += 1
        guard attempts > 1 else {
            throw StandingsDataLoadError(message: "Temporary table data failure")
        }
        return data
    }
}

private struct StandingsDataLoadError: LocalizedError, Sendable {
    let message: String

    var errorDescription: String? { message }
}
