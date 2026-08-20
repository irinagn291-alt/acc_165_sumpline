import SwiftUI

struct NotebookSheet: View {
    let container: SumContainer
    @ObservedObject var navigator: SumplineNavigator
    let digest: SurveyDigest
    let caveDigests: [SurveyDigest]
    let onChange: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Notebook")
                    .font(SumplineFace.caveName(22))
                    .foregroundStyle(SumplineInk.chalk)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Text("CLOSE")
                        .font(SumplineFace.banner())
                        .tracking(0.66)
                        .foregroundStyle(SumplineInk.limestone)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 10)

            HStack(alignment: .top, spacing: 0) {
                notebookSpine
                    .frame(width: 96)
                Rectangle()
                    .fill(SumplineInk.segmentEdge)
                    .frame(width: 1)
                leaf
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(SumplineInk.wetDark.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var notebookSpine: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                spineGroup("Survey", leaves: [.trips, .closure, .network, .rigging])
                spineGroup("Camp", leaves: [.caves, .kit, .guide, .setup])
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
    }

    private func spineGroup(_ title: String, leaves: [NotebookLeaf]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(SumplineFace.banner(9))
                .tracking(0.8)
                .foregroundStyle(SumplineInk.chalk.opacity(0.35))
            ForEach(leaves) { leaf in
                let active = navigator.leaf == leaf
                Button {
                    navigator.leaf = leaf
                } label: {
                    Text(leaf.title)
                        .font(.system(size: 13, weight: active ? .semibold : .regular))
                        .foregroundStyle(active ? SumplineInk.limestone : SumplineInk.chalk.opacity(0.55))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var leaf: some View {
        switch navigator.leaf {
        case .trips:
            TripDiveTraceScreen(digest: digest)
        case .closure:
            ClosureVectorScreen(digest: digest)
        case .network:
            StationNetworkScreen(digest: digest)
        case .rigging:
            PitchElevationScreen(container: container, caveID: digest.cave?.id)
        case .caves:
            CaveShelfScreen(container: container, selected: digest.cave?.id, digests: caveDigests) { caveID in
                navigator.caveID = caveID
                onChange()
                dismiss()
            }
        case .kit:
            EquipmentChecklistView(container: container)
        case .guide:
            CaveReferenceView()
        case .setup:
            CaveSettingsView(container: container) {
                onChange()
            }
        }
    }
}
