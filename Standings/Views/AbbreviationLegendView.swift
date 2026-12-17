import SwiftUI

struct AbbreviationLegendView: View {
    @Binding var isExpanded: Bool
    let maximumWidth: CGFloat

    private let definitions: [AbbreviationDefinition] = [
        AbbreviationDefinition(id: "MP", abbreviation: "MP", meaning: "Matches Played"),
        AbbreviationDefinition(id: "W", abbreviation: "W", meaning: "Wins"),
        AbbreviationDefinition(id: "D", abbreviation: "D", meaning: "Draws"),
        AbbreviationDefinition(id: "L", abbreviation: "L", meaning: "Losses"),
        AbbreviationDefinition(id: "GS", abbreviation: "GS", meaning: "Goals Scored"),
        AbbreviationDefinition(id: "GA", abbreviation: "GA", meaning: "Goals Against"),
        AbbreviationDefinition(id: "GD", abbreviation: "GD", meaning: "Goal Difference"),
        AbbreviationDefinition(id: "Pts", abbreviation: "Pts", meaning: "Points"),
        AbbreviationDefinition(
            id: "Last5",
            abbreviation: "Last 5",
            meaning: "Recent results: W = Win, D = Draw, L = Loss"
        ),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Text("Abbreviations", comment: "Button title for expanding or collapsing the table abbreviation legend.")
                        .font(.caption.weight(.semibold))
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44, alignment: .center)
                .padding(.horizontal, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("abbreviationLegend.toggle")
            .accessibilityLabel(isExpanded ? "Hide abbreviation meanings" : "Show abbreviation meanings")
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(definitions) { definition in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(definition.abbreviation)
                                .font(.caption.weight(.semibold))
                                .frame(minWidth: 36, alignment: .leading)

                            Text(definition.meaning)
                                .font(.caption)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("abbreviationLegend.entry.\(definition.id)")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.top, 4)
                .padding(.bottom, 12)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("abbreviationLegend.list")
            }
        }
        .frame(width: isExpanded ? maximumWidth : nil, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(.quaternary, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle()
                .fill(.regularMaterial)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

private struct AbbreviationDefinition: Identifiable {
    let id: String
    let abbreviation: LocalizedStringResource
    let meaning: LocalizedStringResource
}
