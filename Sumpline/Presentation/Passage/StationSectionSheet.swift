import SwiftUI

struct StationSectionSheet: View {
    let station: String
    let digest: SurveyDigest
    @Environment(\.dismiss) private var dismiss

    private var legs: [SurveyLeg] {
        digest.legs.filter { $0.fromStation == station || $0.toStation == station }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(station)
                        .font(SumplineFace.caveName(22))
                        .foregroundStyle(SumplineInk.chalk)
                    Text(String(format: "\u{2212}%.1f M \u{00B7} %d LEGS", digest.depthMetres(of: station), legs.count))
                        .font(SumplineFace.banner(10))
                        .tracking(0.6)
                        .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                }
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
            .padding(.bottom, 14)

            if legs.isEmpty {
                SumplineNote(
                    headline: "No passage dimensions",
                    detail: "Left, right, up and down readings draw the passage around this station."
                )
                .frame(maxHeight: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(legs) { leg in
                            sectionCard(leg)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 220)
                Spacer(minLength: 0)
            }
        }
        .background(SumplineInk.wetDark.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func sectionCard(_ leg: SurveyLeg) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Canvas { context, size in
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                let scale = PassageOutline.fitScale(
                    legs: [(left: leg.left, right: leg.right, up: leg.up, down: leg.down)],
                    side: min(size.width, size.height) * 0.72
                )
                let corners = PassageOutline.corners(
                    left: leg.left,
                    right: leg.right,
                    up: leg.up,
                    down: leg.down
                )
                var path = Path()
                for (index, corner) in corners.enumerated() {
                    let point = CGPoint(x: centre.x + corner.x * scale, y: centre.y - corner.y * scale)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
                context.fill(path, with: .color(SumplineInk.sidePassage.opacity(0.22)))
                context.stroke(
                    path,
                    with: .color(SumplineInk.limestone),
                    style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)
                )
                var cross = Path()
                cross.move(to: CGPoint(x: centre.x - 5, y: centre.y))
                cross.addLine(to: CGPoint(x: centre.x + 5, y: centre.y))
                cross.move(to: CGPoint(x: centre.x, y: centre.y - 5))
                cross.addLine(to: CGPoint(x: centre.x, y: centre.y + 5))
                context.stroke(cross, with: .color(SumplineInk.terminus), lineWidth: 1.4)
            }
            .frame(width: 150, height: 130)
            Text("\(leg.fromStation)\u{2192}\(leg.toStation)")
                .font(SumplineFace.figureBold(12))
                .foregroundStyle(SumplineInk.limestone)
            Text(String(format: "L%.1f R%.1f U%.1f D%.1f", leg.left, leg.right, leg.up, leg.down))
                .font(SumplineFace.figure(10))
                .foregroundStyle(SumplineInk.chalk.opacity(0.5))
            Text(String(format: "%.1f m  %.0f\u{00B0}  %+.0f\u{00B0}", leg.tapeMetres, leg.compassDegrees, leg.clinoDegrees))
                .font(SumplineFace.figure(10))
                .foregroundStyle(SumplineInk.chalk.opacity(0.5))
        }
        .padding(12)
        .background(SumplineInk.segmentEdge.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.panel))
    }
}

#if DEBUG
#Preview {
    StationSectionSheet(station: "A2", digest: .preview)
}
#endif
