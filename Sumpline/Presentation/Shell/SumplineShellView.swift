import SwiftUI

struct SumplineShellView: View {
    let container: SumContainer
    @StateObject private var navigator = SumplineNavigator()
    @State private var digest = SurveyDigest.empty
    @State private var booted = false
    @State private var bootError: String?

    var body: some View {
        ZStack {
            SumplineInk.wetDark.ignoresSafeArea()
            if booted {
                shell
            } else {
                opening
            }
        }
        .preferredColorScheme(.dark)
        .task { await boot() }
    }

    private var opening: some View {
        VStack(spacing: 10) {
            Text("Sumpline")
                .font(SumplineFace.caveName(30))
                .foregroundStyle(SumplineInk.limestone)
            if let bootError {
                Text(bootError)
                    .font(SumplineFace.banner(12))
                    .foregroundStyle(SumplineInk.terminus)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
    }

    private var shell: some View {
        VStack(spacing: 0) {
            SumplineHeader(
                caveName: digest.cave?.name ?? "Sumpline",
                banner: digest.banner,
                caves: navigator.caves,
                onPickCave: { id in
                    navigator.caveID = id
                    Task { await reload() }
                },
                trailingTitle: "Notebook",
                trailingAction: { navigator.notebookOpen = true }
            )
            SumplineSegmentBar(
                lenses: SumplineLens.allCases,
                title: { $0.title },
                selection: $navigator.lens
            )
            lens
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(isPresented: $navigator.notebookOpen) {
            NotebookSheet(container: container, navigator: navigator, digest: digest, caveDigests: navigator.caveDigests) {
                Task { await reload() }
            }
        }
        .sheet(item: $navigator.focus) { focus in
            StationSectionSheet(station: focus.id, digest: digest)
        }
    }

    @ViewBuilder
    private var lens: some View {
        switch navigator.lens {
        case .profile:
            DepthProfileScreen(digest: digest, selected: navigator.focus?.id) { node in
                navigator.focus = StationFocus(id: node.station)
            }
        case .plan:
            PlanNetworkScreen(digest: digest)
        case .legs:
            LegSightingScreen(container: container, digest: digest) {
                Task { await reload() }
            }
        }
    }

    private func boot() async {
        do {
            try await container.seeder.seedIfEmpty()
            bootError = nil
        } catch {
            bootError = error.localizedDescription
        }
        await reload()
        booted = true
    }

    private func reload() async {
        do {
            let caves = try await container.caveRepository.fetchAll().sorted { $0.name < $1.name }
            navigator.caves = caves
            var digests: [SurveyDigest] = []
            for cave in caves {
                if let built = try? await container.buildDigest(caveID: cave.id) {
                    digests.append(built)
                }
            }
            navigator.caveDigests = digests
            digest = try await container.buildDigest(caveID: navigator.caveID)
            navigator.caveID = digest.cave?.id
        } catch {
            bootError = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview {
    SumplineShellView(container: .preview())
}
#endif
