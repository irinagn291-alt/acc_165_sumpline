import SwiftUI

/// The depth cross-section: scale, gridlines, main line, dashed side passages, stations, terminus.
struct DepthSectionCanvas: View {
    let mainLine: [SectionNode]
    let branches: [SectionBranch]
    var selected: String?
    var onPick: (SectionNode) -> Void = { _ in }

    private let scaleColumn: CGFloat = 52
    private let topInset: CGFloat = 10
    private let bottomInset: CGFloat = 16
    private let trailingInset: CGFloat = 10

    var body: some View {
        GeometryReader { proxy in
            let rect = plotRect(in: proxy.size)
            let frame = DepthSectionGeometry.frame(mainLine: mainLine, branches: branches)
            Canvas { context, _ in
                drawGrid(in: context, rect: rect, frame: frame)
                drawBranches(in: context, rect: rect, frame: frame)
                drawMainLine(in: context, rect: rect, frame: frame)
                drawStations(in: context, rect: rect, frame: frame)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        let candidates = mainLine + branches.flatMap(\.nodes)
                        if let node = DepthSectionGeometry.nearestNode(
                            to: value.location,
                            among: candidates,
                            frame: frame,
                            in: rect
                        ) {
                            onPick(node)
                        }
                    }
            )
        }
        .accessibilityLabel("Depth cross-section")
    }

    private func plotRect(in size: CGSize) -> CGRect {
        CGRect(
            x: scaleColumn,
            y: topInset,
            width: max(size.width - scaleColumn - trailingInset, 1),
            height: max(size.height - topInset - bottomInset, 1)
        )
    }

    private func drawGrid(in context: GraphicsContext, rect: CGRect, frame: SectionFrame) {
        for tick in frame.depthTicks {
            let y = DepthSectionGeometry.tickOffset(tick, frame: frame, in: rect)
            var line = Path()
            line.move(to: CGPoint(x: rect.minX, y: y))
            line.addLine(to: CGPoint(x: rect.maxX, y: y))
            context.stroke(line, with: .color(SumplineInk.gridline), lineWidth: 1)

            let label = Text(DepthSectionGeometry.tickLabel(tick))
                .font(SumplineFace.figure(12))
                .foregroundStyle(SumplineInk.chalk.opacity(0.55))
            context.draw(context.resolve(label), at: CGPoint(x: rect.minX - 12, y: y), anchor: .trailing)
        }
    }

    private func drawBranches(in context: GraphicsContext, rect: CGRect, frame: SectionFrame) {
        for branch in branches {
            guard let anchor = mainLine.first(where: { $0.station == branch.parent }) else { continue }
            var path = Path()
            path.move(to: DepthSectionGeometry.plot(anchor, frame: frame, in: rect))
            for node in branch.nodes {
                path.addLine(to: DepthSectionGeometry.plot(node, frame: frame, in: rect))
            }
            context.stroke(
                path,
                with: .color(SumplineInk.sidePassage),
                style: StrokeStyle(lineWidth: 1.6, dash: [4, 3])
            )
        }
    }

    private func drawMainLine(in context: GraphicsContext, rect: CGRect, frame: SectionFrame) {
        guard mainLine.count > 1 else { return }
        var path = Path()
        for (index, node) in mainLine.enumerated() {
            let point = DepthSectionGeometry.plot(node, frame: frame, in: rect)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        context.stroke(
            path,
            with: .color(SumplineInk.limestone),
            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawStations(in context: GraphicsContext, rect: CGRect, frame: SectionFrame) {
        let terminus = mainLine.last
        for node in mainLine.dropLast() {
            let point = DepthSectionGeometry.plot(node, frame: frame, in: rect)
            let ring = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
            context.fill(ring, with: .color(SumplineInk.wetDark))
            context.stroke(ring, with: .color(SumplineInk.limestone), lineWidth: 2)
            if node.station == selected {
                let halo = Path(ellipseIn: CGRect(x: point.x - 9, y: point.y - 9, width: 18, height: 18))
                context.stroke(halo, with: .color(SumplineInk.limestone.opacity(0.45)), lineWidth: 1)
            }
        }
        for branch in branches {
            for node in branch.nodes {
                let point = DepthSectionGeometry.plot(node, frame: frame, in: rect)
                let dot = Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6))
                context.fill(dot, with: .color(SumplineInk.wetDark))
                context.stroke(dot, with: .color(SumplineInk.sidePassage), lineWidth: 1.6)
            }
        }
        if let terminus {
            let point = DepthSectionGeometry.plot(terminus, frame: frame, in: rect)
            let dot = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
            context.fill(dot, with: .color(SumplineInk.terminus))
        }
    }
}
