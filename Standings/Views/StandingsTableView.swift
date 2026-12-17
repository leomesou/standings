import SwiftUI
import ComposableArchitecture
import UIKit

struct StandingsTableView: View {
    let store: StoreOf<StandingsFeature>

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var scaledRowHeight: CGFloat = StandingsLayout.rowHeight
    @State private var bodyPosition = ScrollPosition(idType: Int.self)
    @State private var headerPosition = ScrollPosition(idType: Int.self)
    @State private var frozenColumnsPosition = ScrollPosition(idType: Int.self)

    private var rowHeight: CGFloat {
        max(StandingsLayout.rowHeight, scaledRowHeight)
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(store.columns.prefix(StandingsLayout.frozenColumnCount)) { column in
                            headerCell(for: column)
                        }
                    }
                    .contentShape(Rectangle())
                    .accessibilityScrollAction { edge in
                        moveTableScroll(to: edge)
                    }
                    .simultaneousGesture(movementGesture)

                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            ForEach(store.columns.dropFirst(StandingsLayout.frozenColumnCount)) { column in
                                headerCell(for: column)
                            }
                        }
                    }
                    .scrollIndicators(.visible)
                    .scrollDisabled(true)
                    .scrollPosition($headerPosition)
                    .accessibilityIdentifier("table.header.scroll")
                    .accessibilityScrollAction { edge in
                        moveTableScroll(to: edge)
                    }
                    .simultaneousGesture(movementGesture)
                }
                .accessibilityIdentifier("table.header.frozen")
                .frame(height: rowHeight)
                .zIndex(1)

                HStack(spacing: 0) {
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            ForEach(store.rows) { row in
                                HStack(spacing: 0) {
                                    ForEach(store.columns.prefix(StandingsLayout.frozenColumnCount)) { column in
                                        valueCell(for: row, column: column)
                                    }
                                }
                            }
                        }
                    }
                    .frame(width: store.frozenWidth)
                    .scrollIndicators(.visible)
                    .scrollDisabled(true)
                    .scrollPosition($frozenColumnsPosition)
                    .accessibilityIdentifier("table.frozenColumns.scroll")
                    .accessibilityScrollAction { edge in
                        moveTableScroll(to: edge)
                    }
                    .simultaneousGesture(movementGesture)

                    ScrollView([.horizontal, .vertical]) {
                        VStack(spacing: 0) {
                            ForEach(store.rows) { row in
                                HStack(spacing: 0) {
                                    ForEach(store.columns.dropFirst(StandingsLayout.frozenColumnCount)) { column in
                                        valueCell(for: row, column: column)
                                    }
                                }
                            }
                        }
                    }
                    .scrollIndicators(.visible)
                    .scrollDisabled(true)
                    .scrollPosition($bodyPosition)
                    .accessibilityIdentifier("table.body.scroll")
                    .accessibilityScrollAction { edge in
                        moveTableScroll(to: edge)
                    }
                    .simultaneousGesture(movementGesture)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .background(Color(uiColor: .systemBackground))
            .overlay(alignment: .topLeading) {
                if !store.columns.isEmpty && !store.rows.isEmpty {
                    Rectangle()
                        .fill(.quaternary)
                        .frame(
                            width: 1,
                            height: min(
                                CGFloat(store.rows.count) * rowHeight,
                                max(0, geometry.size.height - rowHeight)
                            )
                        )
                        .offset(x: store.frozenWidth - 1, y: rowHeight)
                        .allowsHitTesting(false)
                }
            }
            .onAppear {
                store.send(.viewportSizeChanged(geometry.size))
                store.send(.rowHeightChanged(rowHeight))
            }
            .onChange(of: geometry.size) { _, size in
                store.send(.viewportSizeChanged(size))
            }
            .onChange(of: store.columns) { _, _ in
                updateColumnWidths()
            }
            .onChange(of: store.rows) { _, _ in
                updateColumnWidths()
            }
            .onChange(of: dynamicTypeSize) { _, _ in
                updateColumnWidths()
            }
            .onChange(of: rowHeight) { _, height in
                updateColumnWidths()
                store.send(.rowHeightChanged(height))
            }
            .onChange(of: store.scrollOffset) { _, offset in
                synchronizeScroll(to: offset)
            }
            .overlay {
                switch store.loadState {
                case .idle, .loaded:
                    EmptyView()
                case .loading:
                    ProgressView()
                case let .failed(message):
                    VStack(spacing: 12) {
                        Text("Unable to load table")
                            .font(.headline)
                        Text(message)
                            .multilineTextAlignment(.center)
                        Button("Try Again") {
                            store.send(.load)
                        }
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .task {
                store.send(.load)
            }
        }
    }

    private func moveTableScroll(to edge: Edge) {
        let horizontalStep = max(StandingsLayout.minimumColumnWidth, store.viewportSize.width / 2)
        let verticalStep = max(rowHeight * 4, store.viewportSize.height / 2)
        let translation: CGSize

        switch edge {
        case .leading:
            translation = CGSize(width: horizontalStep, height: 0)
        case .trailing:
            translation = CGSize(width: -horizontalStep, height: 0)
        case .top:
            translation = CGSize(width: 0, height: verticalStep)
        case .bottom:
            translation = CGSize(width: 0, height: -verticalStep)
        }

        store.send(.dragChanged(translation: translation))
        store.send(.dragEnded)
    }

    private var movementGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                store.send(.dragChanged(translation: value.translation))
            }
            .onEnded { _ in
                store.send(.dragEnded)
            }
    }

    private func headerCell(for column: StandingsColumn) -> StandingsCellView {
        StandingsCellView(
            column.title,
            width: store.columnWidths.width(for: column.widthRole),
            rowHeight: rowHeight,
            header: true,
            alignment: column.widthRole == .club ? .leading : .center,
            accessibilityIdentifier: "table.header.column.\(column.id)"
        )
    }

    private func valueCell(
        for row: StandingRow,
        column: StandingsColumn
    ) -> StandingsCellView {
        let value = row.cells[column.id]
        return StandingsCellView(
            value,
            width: store.columnWidths.width(for: column.widthRole),
            rowHeight: rowHeight,
            alignment: column.widthRole == .club ? .leading : .center,
            emphasizesValue: column.emphasizesValue,
            matchResults: column.widthRole == .last5 && !row.last5Results.isEmpty
                ? row.last5Results
                : nil,
            spokenLabel: accessibilityLabel(for: column, value: value),
            accessibilityIdentifier: "table.cell.row.\(row.id).column.\(column.id)"
        )
    }

    private func synchronizeScroll(to offset: CGPoint) {
        bodyPosition.scrollTo(x: offset.x, y: offset.y)
        headerPosition.scrollTo(x: offset.x)
        frozenColumnsPosition.scrollTo(y: offset.y)
    }

    private func updateColumnWidths() {
        let bodyFont = UIFont.preferredFont(forTextStyle: .caption1)
        let headerFont = UIFont.systemFont(ofSize: bodyFont.pointSize, weight: .bold)
        let widths = StandingsColumnWidths.measure(
            columns: store.columns,
            rows: store.rows,
            bodyFont: bodyFont,
            headerFont: headerFont,
            rowHeight: rowHeight
        )
        store.send(.columnWidthsChanged(widths))
    }

    private func accessibilityLabel(for column: StandingsColumn, value: String) -> String {
        let columnTitle = column.title.isEmpty ? String(localized: "Position") : column.title
        return String(
            localized: "\(columnTitle): \(value)",
            comment: "Accessibility label for a table cell, combining the column title and its value."
        )
    }
}

#Preview {
    StandingsTableView(
        store: Store(initialState: StandingsFeature.State()) {
            StandingsFeature()
        }
    )
}
