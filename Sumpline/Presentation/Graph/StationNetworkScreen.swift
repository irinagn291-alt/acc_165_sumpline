import SwiftUI

struct StationNetworkScreen: View {
    let digest: SurveyDigest
    @State private var picked: String?

    var body: some View {
        VStack(spacing: 14) {
            if digest.coordinates.count < 2 {
                SumplineNote(
                    headline: "Network is empty",
                    detail: "Stations connect as soon as two legs share a name. Tap a station to read its links."
                )
                .frame(maxHeight: .infinity)
            } else {
                network
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                SumplineReadout(entries: readout)
            }
        }
        .padding(.bottom, 18)
    }

    private var readout: [SumplineReadout.Entry] {
        let degrees = PlanProjection.stationDegrees(legs: digest.reduced)
        let junctions = degrees.values.filter { $0 > 2 }.count
        guard let picked else {
            return [
                .init(label: "Stations", value: "\(digest.coordinates.count)"),
                .init(label: "Links", value: "\(digest.reduced.count)"),
                .init(label: "Junctions", value: "\(junctions)", accent: SumplineInk.terminus),
                .init(label: "Tap", value: "a station")
            ]
        }
        let linked = digest.reduced
            .filter { $0.fromStation == picked || $0.toStation == picked }
        return [
            .init(label: "Station", value: picked),
            .init(label: "Links", value: "\(linked.count)"),
            .init(label: "Depth", value: String(format: "\u{2212}%.1f m", digest.depthMetres(of: picked)), accent: SumplineInk.terminus),
            .init(label: "Nearest", value: String(format: "%.1f m", linked.map(\.length).min() ?? 0))
        ]
    }

    private var network: some View {
        GeometryReader { proxy in
            let rect = CGRect(origin: .zero, size: proxy.size).insetBy(dx: 28, dy: 22)
            let window = PlanProjection.window(coordinates: digest.coordinates)
            let degrees = PlanProjection.stationDegrees(legs: digest.reduced)
            let trunk = SectionTraverse.trunkEdges(mainLine: digest.mainLine)

            Canvas { context, _ in
                for leg in digest.reduced {
                    guard
                        let from = digest.coordinates[leg.fromStation],
                        let to = digest.coordinates[leg.toStation]
                    else { continue }
                    let a = PlanProjection.place(from, window: window, in: rect)
                    let b = PlanProjection.place(to, window: window, in: rect)
                    var path = Path()
                    path.move(to: a)
                    path.addLine(to: b)
                    let onTrunk = trunk.contains(SectionTraverse.edgeKey(leg.fromStation, leg.toStation))
                    context.stroke(
                        path,
                        with: .color(onTrunk ? SumplineInk.limestone : SumplineInk.sidePassage),
                        style: StrokeStyle(
                            lineWidth: onTrunk ? 2.2 : 1.6,
                            lineCap: .round,
                            dash: onTrunk ? [] : [4, 3]
                        )
                    )
                    let midpoint = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                    let label = Text(String(format: "%.0f", leg.length))
                        .font(SumplineFace.figure(8))
                        .foregroundStyle(SumplineInk.chalk.opacity(0.35))
                    context.draw(context.resolve(label), at: midpoint)
                }

                for name in digest.stationNames {
                    guard let point = digest.coordinates[name] else { continue }
                    let placed = PlanProjection.place(point, window: window, in: rect)
                    let junction = (degrees[name] ?? 0) > 2
                    let radius: CGFloat = junction ? 5.5 : 4.5
                    let ring = Path(ellipseIn: CGRect(
                        x: placed.x - radius,
                        y: placed.y - radius,
                        width: radius * 2,
                        height: radius * 2
                    ))
                    context.fill(ring, with: .color(SumplineInk.wetDark))
                    context.stroke(
                        ring,
                        with: .color(junction ? SumplineInk.terminus : SumplineInk.limestone),
                        lineWidth: 2
                    )
                    if name == picked {
                        let halo = Path(ellipseIn: CGRect(
                            x: placed.x - radius - 5,
                            y: placed.y - radius - 5,
                            width: (radius + 5) * 2,
                            height: (radius + 5) * 2
                        ))
                        context.stroke(halo, with: .color(SumplineInk.limestone.opacity(0.5)), lineWidth: 1)
                    }
                    let label = Text(name)
                        .font(SumplineFace.figure(9))
                        .foregroundStyle(SumplineInk.chalk.opacity(name == picked ? 0.9 : 0.5))
                    context.draw(
                        context.resolve(label),
                        at: CGPoint(x: placed.x + radius + 3, y: placed.y - radius - 3),
                        anchor: .leading
                    )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        picked = nearestStation(to: value.location, window: window, in: rect)
                    }
            )
            .accessibilityLabel("Station network")
        }
    }

    private func nearestStation(to point: CGPoint, window: PlanWindow, in rect: CGRect) -> String? {
        var best: String?
        var bestDistance: CGFloat = 34
        for (name, coordinate) in digest.coordinates {
            let placed = PlanProjection.place(coordinate, window: window, in: rect)
            let distance = hypot(placed.x - point.x, placed.y - point.y)
            if distance <= bestDistance {
                bestDistance = distance
                best = name
            }
        }
        return best
    }
}

#if DEBUG
#Preview {
    StationNetworkScreen(digest: .preview)
        .background(SumplineInk.wetDark)
}
#endif
