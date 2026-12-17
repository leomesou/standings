import CoreGraphics

enum StandingsLayout {
    static let frozenColumnCount = 2
    static let minimumColumnWidth: CGFloat = 44
    static let defaultScrollableColumnWidth: CGFloat = 110
    static let columnHorizontalPadding: CGFloat = 16
    static let rowHeight: CGFloat = 44
    static let last5ResultCount = 5

    static func resultIconDiameter(rowHeight: CGFloat) -> CGFloat {
        rowHeight * 0.45
    }

    static func resultIconSpacing(rowHeight: CGFloat) -> CGFloat {
        rowHeight * 0.09
    }

    static func resultRingInset(rowHeight: CGFloat) -> CGFloat {
        rowHeight * 0.04
    }

    static func resultRingLineWidth(rowHeight: CGFloat) -> CGFloat {
        rowHeight * 0.04
    }

    static func last5ColumnWidth(rowHeight: CGFloat) -> CGFloat {
        let diameter = resultIconDiameter(rowHeight: rowHeight)
        let spacing = resultIconSpacing(rowHeight: rowHeight)
        let ringOutset = resultRingInset(rowHeight: rowHeight)
            + resultRingLineWidth(rowHeight: rowHeight) / 2

        return ceil(
            CGFloat(last5ResultCount) * diameter
                + CGFloat(last5ResultCount - 1) * spacing
                + ringOutset * 2
                + columnHorizontalPadding
        )
    }
}
