import ComposableArchitecture

@DependencyClient
struct StandingsClient {
    var fetch: @Sendable () async throws -> StandingsPresentationData
}

extension StandingsClient: TestDependencyKey {
    static let previewValue = Self(fetch: {
        try StandingsDocument.load().presentationData
    })
    static let testValue = Self()
}

extension StandingsClient: DependencyKey {
    static let liveValue = Self(fetch: {
        try await Task.sleep(for: .seconds(1))
        return try StandingsDocument.load().presentationData
    })
}

extension DependencyValues {
    var standingsClient: StandingsClient {
        get { self[StandingsClient.self] }
        set { self[StandingsClient.self] = newValue }
    }
}
