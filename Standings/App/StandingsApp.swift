import SwiftUI
import ComposableArchitecture

@main
struct StandingsApp: App {
    private let store = Store(initialState: StandingsFeature.State()) {
        StandingsFeature()
    }

    var body: some Scene {
        WindowGroup {
            StandingsScreenView(store: store)
        }
    }
}
