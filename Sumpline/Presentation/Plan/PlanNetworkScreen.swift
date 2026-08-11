import SwiftUI

struct PlanNetworkScreen: View {
    let digest: SurveyDigest
    @State private var zoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var settledZoom: CGFloat = 1
    @State private var settledOffset: CGSize = .zero

    private var window: PlanWindow {
        PlanProjection.window(coordinates: digest.coordinates)
    }

    var body: some View {
        if digest.coordinates.isEmpty {
            SumplineNote(
                headline: "No plan to draw",
                detail: "The plan projects reduced legs looking down. Record a leg to start it."
            )
            .frame(maxHeight: .infinity)
        } else {
            ZStack(alignment: .bottom) {
                plan
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                SumplineReadout(entries: [
                    .init(label: "Stations", value: "\(digest.coordinates.count)"),
                    .init(label: "Legs", value: "\(digest.legs.count)"),
                    .init(label: "Length", value: String(format: "%.0f m", digest.totalLengthMetres)),
                    .init(label: "Scale", value: String(format: "%.0f m", PlanProjection.scaleBarMetres(window: window)))
                ])
                .padding(.vertical, 10)
                .background(SumplineInk.wetDark.opacity(0.88))
            }
        }
    }

    private var plan: some View {
        let magnification = zoom
        let pan = offset
        return Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 24, dy: 24)
            let plan = PlanProjection.window(coordinates: digest.coordinates)
            let trunk = SectionTraverse.trunkEdges(mainLine: digest.mainLine)
            let degrees = PlanProjection.stationDegrees(legs: digest.reduced)

            func place(_ name: String) -> CGPoint? {
                guard let point = digest.coordinates[name] else { return nil }
                let base = PlanProjection.place(point, window: plan, in: rect)
                return CGPoint(
                    x: (base.x - rect.midX) * magnification + rect.midX + pan.width,
                    y: (base.y - rect.midY) * magnification + rect.midY + pan.height
                )
            }

            for leg in digest.reduced {
                guard let from = place(leg.fromStation), let to = place(leg.toStation) else { continue }
                var path = Path()
                path.move(to: from)
                path.addLine(to: to)
                if trunk.contains(SectionTraverse.edgeKey(leg.fromStation, leg.toStation)) {
                    context.stroke(
                        path,
                        with: .color(SumplineInk.limestone),
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                    )
                } else {
                    context.stroke(
                        path,
                        with: .color(SumplineInk.sidePassage),
                        style: StrokeStyle(lineWidth: 1.6, dash: [4, 3])
                    )
                }
            }

            for name in digest.stationNames {
                guard let point = place(name) else { continue }
                let junction = (degrees[name] ?? 0) > 2
                let radius: CGFloat = junction ? 4 : 3
                let dot = Path(ellipseIn: CGRect(
                    x: point.x - radius,
                    y: point.y - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
                context.fill(dot, with: .color(SumplineInk.wetDark))
                context.stroke(dot, with: .color(junction ? SumplineInk.terminus : SumplineInk.limestone), lineWidth: 1.6)
                let label = Text(name)
                    .font(SumplineFace.figure(8))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.45))
                context.draw(context.resolve(label), at: CGPoint(x: point.x + 7, y: point.y - 7), anchor: .leading)
            }

            if let terminus = digest.terminus, let point = place(terminus.station) {
                let dot = Path(ellipseIn: CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10))
                context.fill(dot, with: .color(SumplineInk.terminus))
            }

            drawNorth(in: context, rect: rect)
            drawScaleBar(in: context, rect: rect, window: plan, magnification: magnification)
            drawRose(in: context, rect: rect)
        }
        .contentShape(Rectangle())
        .gesture(
            MagnifyGesture()
                .onChanged { value in zoom = max(0.4, min(settledZoom * value.magnification, 6)) }
                .onEnded { _ in settledZoom = zoom }
                .simultaneously(with: DragGesture()
                    .onChanged { value in
                        offset = CGSize(
                            width: settledOffset.width + value.translation.width,
                            height: settledOffset.height + value.translation.height
                        )
                    }
                    .onEnded { _ in settledOffset = offset }
                )
        )
        .accessibilityLabel("Survey plan, pinch to zoom")
    }

    private func drawNorth(in context: GraphicsContext, rect: CGRect) {
        let tip = CGPoint(x: rect.maxX - 10, y: rect.minY + 4)
        var arrow = Path()
        arrow.move(to: tip)
        arrow.addLine(to: CGPoint(x: tip.x, y: tip.y + 22))
        context.stroke(arrow, with: .color(SumplineInk.chalk.opacity(0.4)), lineWidth: 1)
        var head = Path()
        head.move(to: tip)
        head.addLine(to: CGPoint(x: tip.x - 4, y: tip.y + 7))
        head.addLine(to: CGPoint(x: tip.x + 4, y: tip.y + 7))
        head.closeSubpath()
        context.fill(head, with: .color(SumplineInk.chalk.opacity(0.4)))
        let label = Text("N")
            .font(SumplineFace.figure(8))
            .foregroundStyle(SumplineInk.chalk.opacity(0.4))
        context.draw(context.resolve(label), at: CGPoint(x: tip.x, y: tip.y + 30))
    }

    private func drawScaleBar(in context: GraphicsContext, rect: CGRect, window: PlanWindow, magnification: CGFloat) {
        let metres = PlanProjection.scaleBarMetres(window: window)
        let side = min(rect.width, rect.height)
        let length = CGFloat(metres / window.span) * side * magnification
        let y = rect.maxY - 4
        var bar = Path()
        bar.move(to: CGPoint(x: rect.minX, y: y))
        bar.addLine(to: CGPoint(x: rect.minX + length, y: y))
        context.stroke(bar, with: .color(SumplineInk.chalk.opacity(0.4)), lineWidth: 1.5)
        let label = Text(String(format: "%.0f m", metres))
            .font(SumplineFace.figure(8))
            .foregroundStyle(SumplineInk.chalk.opacity(0.4))
        context.draw(context.resolve(label), at: CGPoint(x: rect.minX, y: y - 9), anchor: .leading)
    }

    private func drawRose(in context: GraphicsContext, rect: CGRect) {
        let bins = PlanProjection.bearingBins(digest.legs.map(\.compassDegrees))
        guard let peak = bins.max(), peak > 0 else { return }
        let radius: CGFloat = 26
        let centre = CGPoint(x: rect.maxX - radius - 4, y: rect.maxY - radius - 4)
        let outline = Path(ellipseIn: CGRect(
            x: centre.x - radius,
            y: centre.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        context.stroke(outline, with: .color(SumplineInk.gridline), lineWidth: 1)
        let sector = 360.0 / Double(bins.count)
        for (index, count) in bins.enumerated() where count > 0 {
            let start = Angle.degrees(Double(index) * sector - 90)
            let end = Angle.degrees(Double(index + 1) * sector - 90)
            var wedge = Path()
            wedge.move(to: centre)
            wedge.addArc(
                center: centre,
                radius: radius * CGFloat(count) / CGFloat(peak),
                startAngle: start,
                endAngle: end,
                clockwise: false
            )
            wedge.closeSubpath()
            context.fill(wedge, with: .color(SumplineInk.sidePassage.opacity(0.55)))
        }
    }
}

#if DEBUG
#Preview {
    PlanNetworkScreen(digest: .preview)
        .background(SumplineInk.wetDark)
}
#endif
