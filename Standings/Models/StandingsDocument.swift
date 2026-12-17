import Foundation

struct StandingsColumnTitles: Decodable, Equatable, Sendable {
    let position: String
    let club: String
    let matchesPlayed: String
    let wins: String
    let draws: String
    let losses: String
    let goalsScored: String
    let goalsAgainst: String
    let goalDifference: String
    let points: String
    let last5: String
}

struct Standing: Decodable, Equatable, Identifiable, Sendable {
    let position: Int
    let club: String
    let matchesPlayed: Int
    let wins: Int
    let draws: Int
    let losses: Int
    let goalsScored: Int
    let goalsAgainst: Int
    let goalDifference: Int
    let points: Int
    let last5: [MatchResult]

    var id: Int { position }
}

struct StandingsDocument: Decodable, Equatable, Sendable {
    let header: StandingsColumnTitles
    let body: [Standing]

    static func load(from bundle: Bundle = .main) throws -> Self {
        guard let url = bundle.url(forResource: "table-data", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }

        let data = try Foundation.Data(contentsOf: url)
        return try JSONDecoder().decode(Self.self, from: data)
    }

    var presentationData: StandingsPresentationData {
        let headerTitles = [
            "",
            header.club,
            header.matchesPlayed,
            header.wins,
            header.draws,
            header.losses,
            header.goalsScored,
            header.goalsAgainst,
            header.goalDifference,
            header.points,
            header.last5,
        ]
        let widthRoles: [StandingsColumn.WidthRole] = [
            .position,
            .club,
            .common,
            .common,
            .common,
            .common,
            .common,
            .common,
            .common,
            .common,
            .last5,
        ]
        let columns = headerTitles.enumerated().map { index, title in
            StandingsColumn(
                id: index,
                widthRole: widthRoles[index],
                title: title,
                emphasizesValue: index == 9
            )
        }
        let rows = body
            .sorted { $0.position < $1.position }
            .map { standing in
                StandingRow(
                    id: standing.position,
                    cells: [
                        String(standing.position),
                        standing.club,
                        String(standing.matchesPlayed),
                        String(standing.wins),
                        String(standing.draws),
                        String(standing.losses),
                        String(standing.goalsScored),
                        String(standing.goalsAgainst),
                        String(standing.goalDifference),
                        String(standing.points),
                        standing.last5.map(\.displayValue).joined(separator: " "),
                    ],
                    last5Results: standing.last5
                )
            }

        return StandingsPresentationData(columns: columns, rows: rows)
    }
}
