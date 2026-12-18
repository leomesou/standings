import CoreGraphics
import Foundation
import UIKit

enum MatchResult: Int, Decodable, Equatable, Sendable {
    case loss = -1
    case draw = 0
    case win = 1

    var symbolName: String {
        switch self {
        case .loss:
            "xmark"
        case .draw:
            "minus"
        case .win:
            "checkmark"
        }
    }

    var accessibilityName: String {
        switch self {
        case .loss:
            String(localized: "Loss", comment: "Accessibility description for a loss in the recent match results.")
        case .draw:
            String(localized: "Draw", comment: "Accessibility description for a draw in the recent match results.")
        case .win:
            String(localized: "Win", comment: "Accessibility description for a win in the recent match results.")
        }
    }

    var displayValue: String {
        switch self {
        case .loss:
            String(localized: "L", comment: "Abbreviation for a loss in the recent match results.")
        case .draw:
            String(localized: "D", comment: "Abbreviation for a draw in the recent match results.")
        case .win:
            String(localized: "W", comment: "Abbreviation for a win in the recent match results.")
        }
    }
}

struct StandingsColumn: Equatable, Identifiable, Sendable {
    enum WidthRole: Equatable, Sendable {
        case position
        case club
        case common
        case last5
    }

    let id: Int
    let widthRole: WidthRole
    let title: String
    let emphasizesValue: Bool

    init(id: Int, widthRole: WidthRole, title: String, emphasizesValue: Bool = false) {
        self.id = id
        self.widthRole = widthRole
        self.title = title
        self.emphasizesValue = emphasizesValue
    }
}

struct StandingRow: Equatable, Identifiable, Sendable {
    let id: Int
    let cells: [String]
    let last5Results: [MatchResult]

    init(id: Int, cells: [String], last5Results: [MatchResult] = []) {
        self.id = id
        self.cells = cells
        self.last5Results = last5Results
    }
}

struct StandingsPresentationData: Equatable, Sendable {
    let columns: [StandingsColumn]
    let rows: [StandingRow]

    var validationFailure: String? {
        guard columns.enumerated().allSatisfy({ $0.offset == $0.element.id }) else {
            return String(
                localized: "Table columns have invalid identifiers.",
                comment: "Error shown when table data contains columns in an invalid order."
            )
        }

        var rowIDs = Set<Int>()
        for row in rows {
            guard row.cells.count == columns.count else {
                return String(
                    localized: "Table row \(row.id) has an invalid number of values.",
                    comment: "Error shown when a row does not contain one value for every table column."
                )
            }
            guard rowIDs.insert(row.id).inserted else {
                return String(
                    localized: "Table rows have duplicate identifiers.",
                    comment: "Error shown when multiple table rows use the same identifier."
                )
            }
        }

        return nil
    }

    static var mock: Self {
        let titles = ["", "Club", "MP", "W", "D", "L", "GS", "GA", "GD", "Pts", "Last 5"]
        let widthRoles: [StandingsColumn.WidthRole] = [
            .position, .club, .common, .common, .common, .common,
            .common, .common, .common, .common, .last5,
        ]
        let resultPatterns: [[MatchResult]] = [
            [.win, .win, .win, .draw, .win],
            [.draw, .win, .loss, .win, .loss],
            [.loss, .loss, .draw, .win, .draw],
        ]
        return Self(
            columns: titles.enumerated().map { index, title in
                StandingsColumn(
                    id: index,
                    widthRole: widthRoles[index],
                    title: title,
                    emphasizesValue: index == 9
                )
            },
            rows: (0..<20).map { row in
                let results = resultPatterns[row % resultPatterns.count]
                return StandingRow(
                    id: row,
                    cells: (0..<titles.count).map { column in
                        column == 10
                            ? results.map(\.displayValue).joined(separator: " ")
                            : "R\(row + 1) · C\(column + 1)"
                    },
                    last5Results: results
                )
            }
        )
    }
}

struct StandingsColumnWidths: Equatable, Sendable {
    var position = StandingsLayout.defaultScrollableColumnWidth
    var club = StandingsLayout.defaultScrollableColumnWidth
    var common = StandingsLayout.defaultScrollableColumnWidth
    var last5 = StandingsLayout.defaultScrollableColumnWidth

    func width(for role: StandingsColumn.WidthRole) -> CGFloat {
        switch role {
        case .position: position
        case .club: club
        case .common: common
        case .last5: last5
        }
    }

    static func measure(
        columns: [StandingsColumn],
        rows: [StandingRow],
        bodyFont: UIFont,
        headerFont: UIFont,
        rowHeight: CGFloat
    ) -> Self {
        let positionWidth = fittedWidth(for: (10...99).map(String.init), font: bodyFont)

        let clubColumn = columns.first { $0.widthRole == .club }
        let clubValues = clubColumn.map { column in
            rows.compactMap { row in
                row.cells.indices.contains(column.id) ? row.cells[column.id] : nil
            }
        } ?? []
        let clubWidth = max(
            fittedWidth(for: clubColumn.map { [$0.title] } ?? [], font: headerFont),
            fittedWidth(for: clubValues, font: bodyFont)
        )

        let commonColumns = columns.filter { $0.widthRole == .common }
        let commonHeaderWidth = fittedWidth(for: commonColumns.map(\.title), font: headerFont)
        let commonValueWidth = fittedWidth(
            for: commonColumns.flatMap { column in
                rows.compactMap { row in
                    row.cells.indices.contains(column.id) ? row.cells[column.id] : nil
                }
            },
            font: bodyFont
        )
        let commonWidth = max(commonHeaderWidth, commonValueWidth)

        let last5Column = columns.first { $0.widthRole == .last5 }
        let last5Width = max(
            fittedWidth(for: last5Column.map { [$0.title] } ?? [], font: headerFont),
            StandingsLayout.last5ColumnWidth(rowHeight: rowHeight)
        )

        return Self(
            position: positionWidth,
            club: clubWidth,
            common: commonWidth,
            last5: last5Width
        )
    }

    private static func fittedWidth(for values: [String], font: UIFont) -> CGFloat {
        let widestValue = values
            .map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            .max() ?? 0
        return max(
            StandingsLayout.minimumColumnWidth,
            ceil(widestValue + StandingsLayout.columnHorizontalPadding)
        )
    }
}
