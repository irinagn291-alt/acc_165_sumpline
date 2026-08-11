import SwiftUI

struct DepthProfileScreen: View {
    let digest: SurveyDigest
    var selected: String?
    let onPick: (SectionNode) -> Void

    var body: some View {
        if digest.mainLine.count > 1 {
            DepthSectionCanvas(
                mainLine: digest.mainLine,
                branches: digest.branches,
                selected: selected,
                onPick: onPick
            )
        } else {
            SumplineNote(
                headline: "Nothing to plot yet",
                detail: "Sight a leg on the Legs lens and the cross-section draws itself from the reduced data."
            )
            .frame(maxHeight: .infinity)
        }
    }
}

#if DEBUG
#Preview {
    DepthProfileScreen(digest: .preview, onPick: { _ in })
        .background(SumplineInk.wetDark)
}
#endif
