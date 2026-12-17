import CoreGraphics
import Foundation
import ComposableArchitecture

enum StandingsLoadState: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
}

struct StandingsLoadFailure: Error, Equatable, Sendable {
    let message: String
}

@Reducer
struct StandingsFeature {
    @ObservableState
    struct State: Equatable {
        var columns: [StandingsColumn] = []
        var rows: [StandingRow] = []
        var loadState = StandingsLoadState.idle
        var columnWidths = StandingsColumnWidths()
        var viewportSize = CGSize.zero
        var rowHeight = StandingsLayout.rowHeight
        var scrollOffset = CGPoint.zero
        var dragStartOffset: CGPoint?

        var frozenWidth: CGFloat {
            columns.prefix(StandingsLayout.frozenColumnCount).reduce(0) { width, column in
                width + columnWidths.width(for: column.widthRole)
            }
        }

        var scrollableContentWidth: CGFloat {
            columns.dropFirst(StandingsLayout.frozenColumnCount).reduce(0) { width, column in
                width + columnWidths.width(for: column.widthRole)
            }
        }
    }

    enum Action: Equatable {
        case load
        case loadResponse(Result<StandingsPresentationData, StandingsLoadFailure>)
        case columnWidthsChanged(StandingsColumnWidths)
        case viewportSizeChanged(CGSize)
        case rowHeightChanged(CGFloat)
        case dragChanged(translation: CGSize)
        case dragEnded
    }

    @Dependency(\.standingsClient) var standingsClient

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .load:
                guard state.loadState != .loading, state.loadState != .loaded else {
                    return .none
                }

                state.loadState = .loading
                return .run { [standingsClient] send in
                    do {
                        let data = try await standingsClient.fetch()
                        await send(.loadResponse(.success(data)))
                    } catch {
                        await send(.loadResponse(.failure(.init(message: error.localizedDescription))))
                    }
                }

            case let .loadResponse(.success(data)):
                if let validationFailure = data.validationFailure {
                    state.loadState = .failed(validationFailure)
                } else {
                    state.columns = data.columns
                    state.rows = data.rows
                    state.loadState = .loaded
                    clampScrollOffset(&state)
                }
                return .none

            case let .loadResponse(.failure(failure)):
                state.loadState = .failed(failure.message)
                return .none

            case let .columnWidthsChanged(widths):
                state.columnWidths = widths
                clampScrollOffset(&state)
                return .none

            case let .viewportSizeChanged(size):
                state.viewportSize = size
                clampScrollOffset(&state)
                return .none

            case let .rowHeightChanged(height):
                state.rowHeight = max(StandingsLayout.rowHeight, height)
                clampScrollOffset(&state)
                return .none

            case let .dragChanged(translation):
                let start = state.dragStartOffset ?? state.scrollOffset
                if state.dragStartOffset == nil {
                    state.dragStartOffset = start
                }

                let maximumOffset = maximumScrollOffset(for: state)
                state.scrollOffset = CGPoint(
                    x: min(maximumOffset.x, max(0, start.x - translation.width)),
                    y: min(maximumOffset.y, max(0, start.y - translation.height))
                )
                return .none

            case .dragEnded:
                state.dragStartOffset = nil
                return .none
            }
        }
    }

    private func clampScrollOffset(_ state: inout State) {
        let maximumOffset = maximumScrollOffset(for: state)
        state.scrollOffset.x = min(maximumOffset.x, max(0, state.scrollOffset.x))
        state.scrollOffset.y = min(maximumOffset.y, max(0, state.scrollOffset.y))
    }

    private func maximumScrollOffset(for state: State) -> CGPoint {
        let bodyViewportWidth = max(0, state.viewportSize.width - state.frozenWidth)
        let bodyViewportHeight = max(0, state.viewportSize.height - state.rowHeight)

        return CGPoint(
            x: max(0, state.scrollableContentWidth - bodyViewportWidth),
            y: max(0, CGFloat(state.rows.count) * state.rowHeight - bodyViewportHeight)
        )
    }
}
