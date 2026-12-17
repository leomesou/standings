import SwiftUI
import UIKit

struct StandingsCellView: View {
    let title: String
    let width: CGFloat
    let rowHeight: CGFloat
    var header = false
    var alignment: Alignment = .center
    var emphasizesValue = false
    var matchResults: [MatchResult]?
    var spokenLabel: String?
    var accessibilityIdentifier: String?

    init(
        _ title: String,
        width: CGFloat,
        rowHeight: CGFloat = StandingsLayout.rowHeight,
        header: Bool = false,
        alignment: Alignment = .center,
        emphasizesValue: Bool = false,
        matchResults: [MatchResult]? = nil,
        spokenLabel: String? = nil,
        accessibilityIdentifier: String? = nil
    ) {
        self.title = title
        self.width = width
        self.rowHeight = rowHeight
        self.header = header
        self.alignment = alignment
        self.emphasizesValue = emphasizesValue
        self.matchResults = matchResults
        self.spokenLabel = spokenLabel
        self.accessibilityIdentifier = accessibilityIdentifier
    }

    var body: some View {
        Group {
            if let matchResults {
                MatchResultSequenceView(results: matchResults, rowHeight: rowHeight)
                    .padding(.horizontal, StandingsLayout.resultRingInset(rowHeight: rowHeight)
                        + StandingsLayout.resultRingLineWidth(rowHeight: rowHeight) / 2)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(spokenLabel ?? title)
                    .accessibilityValue(
                        matchResults.suffix(StandingsLayout.last5ResultCount)
                            .map(\.accessibilityName)
                            .joined(separator: ", ")
                    )
            } else {
                Text(title)
                    .font(header || emphasizesValue ? .caption.bold() : .caption)
                    .lineLimit(1)
                    .padding(.horizontal, alignment == .leading ? StandingsLayout.columnHorizontalPadding / 2 : 0)
                    .accessibilityLabel(spokenLabel ?? title)
            }
        }
        .frame(width: width, height: rowHeight, alignment: alignment)
        .accessibilityIdentifier(accessibilityIdentifier ?? "")
        .accessibilityAddTraits(header ? .isHeader : [])
        .accessibilityHidden(header && title.isEmpty)
        .background(header ? Color.blue.opacity(0.16) : Color(uiColor: .secondarySystemBackground))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.gray.opacity(0.35))
                .frame(height: 0.5)
                .allowsHitTesting(false)
        }
    }
}

private struct MatchResultSequenceView: View {
    let results: [MatchResult]
    let rowHeight: CGFloat

    private var displayedResults: [MatchResult] {
        Array(results.suffix(StandingsLayout.last5ResultCount))
    }

    var body: some View {
        HStack(spacing: StandingsLayout.resultIconSpacing(rowHeight: rowHeight)) {
            ForEach(Array(0..<StandingsLayout.last5ResultCount), id: \.self) { slot in
                let emptySlotCount = StandingsLayout.last5ResultCount - displayedResults.count
                if slot < emptySlotCount {
                    Color.clear
                        .frame(
                            width: StandingsLayout.resultIconDiameter(rowHeight: rowHeight),
                            height: StandingsLayout.resultIconDiameter(rowHeight: rowHeight)
                        )
                        .accessibilityHidden(true)
                } else {
                    let resultIndex = slot - emptySlotCount
                    let result = displayedResults[resultIndex]
                    resultIcon(result, highlightsRecentResult: resultIndex == displayedResults.count - 1)
                }
            }
        }
    }

    private func resultIcon(_ result: MatchResult, highlightsRecentResult: Bool) -> some View {
        let diameter = StandingsLayout.resultIconDiameter(rowHeight: rowHeight)
        let tint = color(for: result)

        return ZStack {
            Circle()
                .fill(tint)
            Image(systemName: result.symbolName)
                .font(.system(size: diameter * 0.45, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: diameter, height: diameter)
        .overlay {
            if highlightsRecentResult {
                Circle()
                    .stroke(tint, lineWidth: StandingsLayout.resultRingLineWidth(rowHeight: rowHeight))
                    .padding(-StandingsLayout.resultRingInset(rowHeight: rowHeight))
            }
        }
        .accessibilityHidden(true)
    }

    private func color(for result: MatchResult) -> Color {
        switch result {
        case .win:
            .green
        case .draw:
            .gray
        case .loss:
            .red
        }
    }
}
