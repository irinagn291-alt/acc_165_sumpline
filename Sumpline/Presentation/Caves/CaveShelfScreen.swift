import SwiftUI

struct CaveShelfScreen: View {
    let container: SumContainer
    let selected: UUID?
    var digests: [SurveyDigest] = []
    let onChoose: (UUID) -> Void
    @State private var loadedDigests: [SurveyDigest] = []

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(visibleDigests, id: \.shelfID) { digest in
                    card(digest)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .overlay {
            if visibleDigests.isEmpty {
                SumplineNote(
                    headline: "No caves on the shelf",
                    detail: "Each card carries the cave's own profile, drawn from its reduced legs."
                )
            }
        }
        .task { await load() }
        .onAppear { Task { await load() } }
    }

    private var visibleDigests: [SurveyDigest] {
        loadedDigests.isEmpty ? digests : loadedDigests
    }

    private func card(_ digest: SurveyDigest) -> some View {
        let active = digest.cave?.id == selected
        return Button {
            if let id = digest.cave?.id { onChoose(id) }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                DepthSectionCanvas(mainLine: digest.mainLine, branches: digest.branches)
                    .frame(height: 96)
                Text(digest.cave?.name ?? "Cave")
                    .font(SumplineFace.caveName(15))
                    .foregroundStyle(active ? SumplineInk.limestone : SumplineInk.chalk)
                    .lineLimit(1)
                Text((digest.cave?.region ?? "").uppercased())
                    .font(SumplineFace.banner(9))
                    .tracking(0.6)
                    .foregroundStyle(SumplineInk.chalk.opacity(0.45))
                Text(digest.banner)
                    .font(SumplineFace.figure(10))
                    .foregroundStyle(SumplineInk.terminus.opacity(0.85))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(active ? SumplineInk.segmentEdge : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.panel))
            .overlay(
                RoundedRectangle(cornerRadius: SumplineRadius.panel)
                    .stroke(active ? SumplineInk.limestone.opacity(0.6) : SumplineInk.segmentEdge, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func load() async {
        let caves = (try? await container.caveRepository.fetchAll()) ?? []
        var built: [SurveyDigest] = []
        for cave in caves.sorted(by: { $0.name < $1.name }) {
            if let digest = try? await container.buildDigest(caveID: cave.id) {
                built.append(digest)
            }
        }
        loadedDigests = built
    }
}

private extension SurveyDigest {
    var shelfID: String { cave?.id.uuidString ?? "empty" }
}

#if DEBUG
#Preview {
    CaveShelfScreen(container: .preview(), selected: nil, onChoose: { _ in })
        .background(SumplineInk.wetDark)
}
#endif
