import SwiftUI

struct ClosureVectorScreen: View {
    let digest: SurveyDigest
    @State private var index = 0

    private var loops: [LoopClosureResult] {
        (try? CloseSurveyLoopsUseCase()(legs: digest.legs)) ?? []
    }

    private var current: LoopClosureResult? {
        let all = loops
        guard !all.isEmpty else { return nil }
        return all[min(index, all.count - 1)]
    }

    var body: some View {
        VStack(spacing: 14) {
            if let current {
                diagram(current)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(current.loopStations.joined(separator: " \u{2192} "))
                    .font(SumplineFace.figure(11))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                SumplineReadout(entries: [
                    .init(label: "Misclosure", value: String(format: "%.2f m", current.misclosureLength), accent: SumplineInk.terminus),
                    .init(label: "Loop", value: String(format: "%.0f m", current.totalLoopLength)),
                    .init(label: "Relative", value: String(format: "1:%.0f", current.relativeError > 0 ? 1 / current.relativeError : 0)),
                    .init(label: "Verdict", value: ClosureFigure.verdict(relativeError: current.relativeError))
                ])
                if loops.count > 1 {
                    Button {
                        index = (index + 1) % loops.count
                    } label: {
                        Text("NEXT LOOP \(index + 1)/\(loops.count)")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(0.7)
                            .foregroundStyle(SumplineInk.limestone)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                SumplineNote(
                    headline: "No loops to close",
                    detail: "A loop needs a leg back into the surveyed network. Until then there is nothing to distribute."
                )
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.bottom, 18)
    }

    private func diagram(_ result: LoopClosureResult) -> some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 30, dy: 26)
            let raw = ClosureFigure.outline(result: result)
            let corrected = ClosureFigure.correctedOutline(result: result)
            let gain = ClosureFigure.exaggeration(result: result)
            let extent = max(ClosureFigure.span(raw), 1)
            let side = min(rect.width, rect.height)
            let centreEast = ((raw.map(\.x).max() ?? 0) + (raw.map(\.x).min() ?? 0)) / 2
            let centreNorth = ((raw.map(\.y).max() ?? 0) + (raw.map(\.y).min() ?? 0)) / 2

            func place(_ point: CGPoint) -> CGPoint {
                CGPoint(
                    x: rect.midX + (point.x - centreEast) / CGFloat(extent) * side * 0.78,
                    y: rect.midY - (point.y - centreNorth) / CGFloat(extent) * side * 0.78
                )
            }

            var closed = Path()
            for (position, point) in corrected.enumerated() {
                let placed = place(point)
                if position == 0 { closed.move(to: placed) } else { closed.addLine(to: placed) }
            }
            context.stroke(
                closed,
                with: .color(SumplineInk.sidePassage),
                style: StrokeStyle(lineWidth: 1.4, dash: [4, 3])
            )

            var measured = Path()
            for (position, point) in raw.enumerated() {
                let placed = place(point)
                if position == 0 { measured.move(to: placed) } else { measured.addLine(to: placed) }
            }
            context.stroke(
                measured,
                with: .color(SumplineInk.limestone),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )

            for (position, point) in raw.enumerated() where position < result.loopStations.count {
                let placed = place(point)
                let ring = Path(ellipseIn: CGRect(x: placed.x - 4.5, y: placed.y - 4.5, width: 9, height: 9))
                context.fill(ring, with: .color(SumplineInk.wetDark))
                context.stroke(ring, with: .color(SumplineInk.limestone), lineWidth: 2)
                let label = Text(result.loopStations[position])
                    .font(SumplineFace.figure(9))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                context.draw(context.resolve(label), at: CGPoint(x: placed.x + 9, y: placed.y - 9), anchor: .leading)
            }

            guard let tail = raw.last else { return }
            let origin = place(.zero)
            let magnified = place(CGPoint(
                x: CGFloat(Double(tail.x) * gain),
                y: CGFloat(Double(tail.y) * gain)
            ))
            var gap = Path()
            gap.move(to: origin)
            gap.addLine(to: magnified)
            context.stroke(
                gap,
                with: .color(SumplineInk.terminus),
                style: StrokeStyle(lineWidth: 2, lineCap: .round)
            )
            drawArrowHead(in: context, from: origin, to: magnified)

            let ellipse = ClosureFigure.ellipse(result: result)
            let major = CGFloat(ellipse.semiMajorMetres * gain) / CGFloat(extent) * side * 0.78
            let minor = CGFloat(ellipse.semiMinorMetres * gain) / CGFloat(extent) * side * 0.78
            if major > 1 {
                let shape = Path(ellipseIn: CGRect(x: -major, y: -max(minor, 1), width: major * 2, height: max(minor, 1) * 2))
                context.drawLayer { layer in
                    layer.translateBy(x: origin.x, y: origin.y)
                    layer.rotate(by: .radians(-ellipse.rotationRadians))
                    layer.stroke(
                        shape,
                        with: .color(SumplineInk.terminus.opacity(0.7)),
                        style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                    )
                }
            }

            let caption = Text(String(format: "error \u{00D7}%.0f", gain))
                .font(SumplineFace.figure(9))
                .foregroundStyle(SumplineInk.terminus.opacity(0.8))
            context.draw(context.resolve(caption), at: CGPoint(x: rect.minX, y: rect.minY), anchor: .topLeading)
        }
        .accessibilityLabel("Loop misclosure diagram")
    }

    private func drawArrowHead(in context: GraphicsContext, from: CGPoint, to: CGPoint) {
        let angle = atan2(to.y - from.y, to.x - from.x)
        let length: CGFloat = 7
        var head = Path()
        head.move(to: to)
        head.addLine(to: CGPoint(
            x: to.x - length * cos(angle - .pi / 7),
            y: to.y - length * sin(angle - .pi / 7)
        ))
        head.addLine(to: CGPoint(
            x: to.x - length * cos(angle + .pi / 7),
            y: to.y - length * sin(angle + .pi / 7)
        ))
        head.closeSubpath()
        context.fill(head, with: .color(SumplineInk.terminus))
    }
}

#if DEBUG
#Preview {
    ClosureVectorScreen(digest: .preview)
        .background(SumplineInk.wetDark)
}
#endif
