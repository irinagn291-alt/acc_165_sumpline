import SwiftUI

struct PitchElevationScreen: View {
    let container: SumContainer
    let caveID: UUID?
    @State private var pitches: [SurveyPitch] = []
    @State private var index = 0

    private var current: SurveyPitch? {
        guard !pitches.isEmpty else { return nil }
        return pitches[min(index, pitches.count - 1)]
    }

    var body: some View {
        VStack(spacing: 14) {
            if let current {
                if pitches.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(Array(pitches.enumerated()), id: \.element.id) { offset, pitch in
                                Button {
                                    index = offset
                                } label: {
                                    Text(pitch.name)
                                        .font(.system(size: 12, weight: offset == index ? .semibold : .regular))
                                        .foregroundStyle(
                                            offset == index
                                                ? SumplineInk.limestone
                                                : SumplineInk.chalk.opacity(0.45)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
                elevation(current)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                SumplineReadout(entries: entries(current))
                if !current.notes.isEmpty {
                    Text(current.notes)
                        .font(SumplineFace.banner(11))
                        .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                }
            } else {
                SumplineNote(
                    headline: "No pitches rigged",
                    detail: "A pitch draws as an elevation once it carries a depth and its rebelays."
                )
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.bottom, 18)
        .task {
            let all = (try? await container.pitchRepository.fetchAll()) ?? []
            pitches = caveID.map { id in all.filter { $0.caveId == id } } ?? all
            if pitches.isEmpty { pitches = all }
        }
    }

    private func entries(_ pitch: SurveyPitch) -> [SumplineReadout.Entry] {
        let required = SurveyMath.ropeRequirement(depthMetres: pitch.depthMetres, rebelays: pitch.rebelays)
        let shortfall = RiggingElevation.shortfallMetres(packedMetres: pitch.ropeMetres, requiredMetres: required)
        return [
            .init(label: "Drop", value: String(format: "%.0f m", pitch.depthMetres)),
            .init(label: "Rope", value: String(format: "%.0f m", required)),
            .init(label: "Packed", value: String(format: "%.0f m", pitch.ropeMetres)),
            .init(
                label: shortfall > 0 ? "Short by" : "Spare",
                value: String(format: "%.0f m", shortfall > 0 ? shortfall : pitch.ropeMetres - required),
                accent: shortfall > 0 ? SumplineInk.terminus : SumplineInk.limestone
            )
        ]
    }

    private func elevation(_ pitch: SurveyPitch) -> some View {
        Canvas { context, size in
            let rect = CGRect(x: 52, y: 22, width: max(size.width - 72, 1), height: max(size.height - 52, 1))
            let holds = RiggingElevation.ropeLine(
                depthMetres: pitch.depthMetres,
                rebelays: pitch.rebelays,
                deviations: pitch.deviations
            )
            guard !holds.isEmpty else { return }
            let lateral = RiggingElevation.lateralSpanMetres(holds) + 2
            let ticks = DepthSectionGeometry.depthTicks(deepestMetres: pitch.depthMetres)
            let frame = SectionFrame(alongSpan: lateral, depthTicks: ticks)

            func place(_ hold: RopeHold) -> CGPoint {
                CGPoint(
                    x: rect.midX + CGFloat(hold.offsetMetres / lateral) * rect.width,
                    y: DepthSectionGeometry.tickOffset(hold.depthMetres, frame: frame, in: rect)
                )
            }

            for tick in frame.depthTicks {
                let y = DepthSectionGeometry.tickOffset(tick, frame: frame, in: rect)
                var line = Path()
                line.move(to: CGPoint(x: rect.minX, y: y))
                line.addLine(to: CGPoint(x: rect.maxX, y: y))
                context.stroke(line, with: .color(SumplineInk.gridline), lineWidth: 1)
                let label = Text(DepthSectionGeometry.tickLabel(tick))
                    .font(SumplineFace.figure(9))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.35))
                context.draw(context.resolve(label), at: CGPoint(x: rect.minX - 10, y: y), anchor: .trailing)
            }

            var wall = Path()
            wall.move(to: CGPoint(x: rect.midX - rect.width * 0.34, y: rect.minY))
            wall.addLine(to: CGPoint(x: rect.midX - rect.width * 0.30, y: rect.maxY))
            context.stroke(
                wall,
                with: .color(SumplineInk.sidePassage.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.6, dash: [4, 3])
            )

            var rope = Path()
            for (position, hold) in holds.enumerated() {
                let point = place(hold)
                if position == 0 { rope.move(to: point) } else { rope.addLine(to: point) }
            }
            context.stroke(
                rope,
                with: .color(SumplineInk.limestone),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )

            for hold in holds {
                let point = place(hold)
                switch hold.role {
                case .head:
                    var bar = Path()
                    bar.move(to: CGPoint(x: point.x - 16, y: point.y))
                    bar.addLine(to: CGPoint(x: point.x + 16, y: point.y))
                    context.stroke(bar, with: .color(SumplineInk.chalk.opacity(0.7)), lineWidth: 2)
                    for anchor in 0..<max(pitch.anchors, 1) {
                        let x = point.x - 8 + CGFloat(anchor) * 16
                        let bolt = Path(ellipseIn: CGRect(x: x - 3, y: point.y - 3, width: 6, height: 6))
                        context.fill(bolt, with: .color(SumplineInk.chalk.opacity(0.7)))
                    }
                    caption("HEAD", in: context, at: CGPoint(x: point.x + 22, y: point.y))
                case .rebelay:
                    let ring = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
                    context.fill(ring, with: .color(SumplineInk.wetDark))
                    context.stroke(ring, with: .color(SumplineInk.limestone), lineWidth: 2)
                    caption("REBELAY", in: context, at: CGPoint(x: point.x + 10, y: point.y))
                case .deviation:
                    var sling = Path()
                    sling.move(to: CGPoint(x: rect.midX - rect.width * 0.32, y: point.y))
                    sling.addLine(to: point)
                    context.stroke(
                        sling,
                        with: .color(SumplineInk.terminus.opacity(0.8)),
                        style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])
                    )
                    let dot = Path(ellipseIn: CGRect(x: point.x - 3.5, y: point.y - 3.5, width: 7, height: 7))
                    context.fill(dot, with: .color(SumplineInk.terminus))
                    caption("DEVIATION", in: context, at: CGPoint(x: point.x + 9, y: point.y))
                case .landing:
                    let dot = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
                    context.fill(dot, with: .color(SumplineInk.terminus))
                    var floor = Path()
                    floor.move(to: CGPoint(x: point.x - 26, y: point.y + 8))
                    floor.addLine(to: CGPoint(x: point.x + 26, y: point.y + 8))
                    context.stroke(floor, with: .color(SumplineInk.chalk.opacity(0.4)), lineWidth: 1.5)
                }
            }
        }
        .accessibilityLabel("Pitch elevation")
    }

    private func caption(_ text: String, in context: GraphicsContext, at point: CGPoint) {
        let label = Text(text)
            .font(SumplineFace.figure(8))
            .foregroundStyle(SumplineInk.chalk.opacity(0.4))
        context.draw(context.resolve(label), at: point, anchor: .leading)
    }
}

#if DEBUG
#Preview {
    PitchElevationScreen(container: .preview(), caveID: nil)
        .background(SumplineInk.wetDark)
}
#endif
