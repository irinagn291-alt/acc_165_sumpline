import SwiftUI

struct CaveReferenceView: View {
    @State private var query = ""

    private var matches: [CaveReferenceEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return CaveReferenceLibrary.entries }
        return CaveReferenceLibrary.entries.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || $0.body.localizedCaseInsensitiveContains(trimmed)
                || $0.category.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private var categories: [String] {
        Array(Set(matches.map(\.category))).sorted()
    }

    var body: some View {
        List {
            Section {
                TextField("Search grades, symbols, knots", text: $query)
                    .font(SumplineFace.banner(13))
                    .foregroundStyle(SumplineInk.chalk)
                    .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))
            }
            ForEach(categories, id: \.self) { category in
                Section {
                    ForEach(matches.filter { $0.category == category }) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.title)
                                .font(SumplineFace.caveName(15))
                                .foregroundStyle(SumplineInk.limestone)
                            Text(entry.body)
                                .font(SumplineFace.banner(12))
                                .foregroundStyle(SumplineInk.chalk.opacity(0.75))
                        }
                        .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))
                    }
                } header: {
                    Text(category.uppercased())
                        .font(SumplineFace.banner(10))
                        .tracking(0.6)
                        .foregroundStyle(SumplineInk.chalk.opacity(0.45))
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(SumplineInk.wetDark)
    }
}

#if DEBUG
#Preview {
    CaveReferenceView()
        .background(SumplineInk.wetDark)
}
#endif
