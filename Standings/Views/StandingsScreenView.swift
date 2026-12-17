import SwiftUI
import ComposableArchitecture

struct StandingsScreenView: View {
    let store: StoreOf<StandingsFeature>

    @State private var isLegendExpanded = false

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                Text("Standings", comment: "Title above the tournament standings table.")
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .accessibilityIdentifier("standings.title")

                StandingsTableView(store: store)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                AbbreviationLegendView(
                    isExpanded: $isLegendExpanded,
                    maximumWidth: geometry.size.width * 0.9
                )
            }
        }
    }
}
