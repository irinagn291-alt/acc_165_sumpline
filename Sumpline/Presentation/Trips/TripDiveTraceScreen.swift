import SwiftUI

struct TripDiveTraceScreen: View {
    let digest: SurveyDigest
    @State private var chosen: UUID?

    private var traces: [(trip: SurveyTrip, samples: [DiveSample])] {
        digest.trips.compactMap { trip in
            let legs = digest.reducedLegs(inTrip: trip.id)
            guard !legs.isEmpty, let head = legs.first else { return nil }
            let samples = DiveTrace.samples(
                legs: legs,
                startDepthMetres: digest.depthMetres(of: head.fromStation),
                durationHours: trip.durationHours
            )
            return samples.count > 1 ? (trip, samples) : nil
        }
    }

    private var selection: (trip: SurveyTrip, samples: [DiveSample])? {
        let all = traces
        guard !all.isEmpty else { return nil }
        return all.first { $0.trip.id == chosen } ?? all.last
    }

    var body: some View {
        VStack(spacing: 14) {
            if traces.isEmpty {
                SumplineNote(
                    headline: "No trips traced yet",
                    detail: "Each trip reads as a time-against-depth trace once it carries legs."
                )
                .frame(maxHeight: .infinity)
            } else {
                board
                if let selection {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selection.trip.title)
                            .font(SumplineFace.caveName(17))
                            .foregroundStyle(SumplineInk.chalk)
                        Text(selection.trip.startedAt.formatted(date: .abbreviated, time: .omitted).uppercased()
                            + " · " + selection.trip.surveyorNames.joined(separator: ", "))
                            .font(SumplineFace.banner(10))
                            .tracking(0.6)
                            .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)

                    SumplineReadout(entries: [
                        .init(label: "Hours", value: String(format: "%.1f", selection.trip.durationHours)),
                        .init(
                            label: "Surveyed",
                            value: String(format: "%.0f m", SurveyMath.totalLength(digest.legs(inTrip: selection.trip.id)))
                        ),
                        .init(
                            label: "Deepest",
                            value: String(format: "\u{2212}%.0f m", DiveTrace.deepestMetres(selection.samples)),
                            accent: SumplineInk.terminus
                        ),
                        .init(
                            label: "Rate",
                            value: String(
                                format: "%.1f m/h",
                                SurveyMath.surveyRate(
                                    metres: SurveyMath.totalLength(digest.legs(inTrip: selection.trip.id)),
                                    hours: selection.trip.durationHours
                                )
                            )
                        )
                    ])
                }
            }
        }
        .padding(.bottom, 18)
    }

    private var board: some View {
        GeometryReader { proxy in
            let rect = CGRect(
                x: 46,
                y: 12,
                width: max(proxy.size.width - 62, 1),
                height: max(proxy.size.height - 38, 1)
            )
            let all = traces
            let hourSpan = max(DiveTrace.spanHours(all.map(\.samples)), 0.5)
            let ticks = DepthSectionGeometry.depthTicks(
                deepestMetres: all.flatMap(\.samples).map(\.depthMetres).max() ?? 0
            )
            let frame = SectionFrame(alongSpan: hourSpan, depthTicks: ticks)

            Canvas { context, _ in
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

                for hour in 0...Int(hourSpan.rounded(.up)) {
                    let x = rect.minX + CGFloat(Double(hour) / hourSpan) * rect.width
                    guard x <= rect.maxX else { continue }
                    let label = Text("\(hour)h")
                        .font(SumplineFace.figure(8))
                        .foregroundStyle(SumplineInk.chalk.opacity(0.3))
                    context.draw(context.resolve(label), at: CGPoint(x: x, y: rect.maxY + 12))
                }

                for entry in all {
                    let active = entry.trip.id == selection?.trip.id
                    var path = Path()
                    for (index, sample) in entry.samples.enumerated() {
                        let point = place(sample, frame: frame, in: rect)
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    context.stroke(
                        path,
                        with: .color(active ? SumplineInk.limestone : SumplineInk.sidePassage.opacity(0.5)),
                        style: StrokeStyle(lineWidth: active ? 2.5 : 1.4, lineCap: .round, lineJoin: .round)
                    )
                    if active, let last = entry.samples.last {
                        let point = place(last, frame: frame, in: rect)
                        let dot = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
                        context.fill(dot, with: .color(SumplineInk.terminus))
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        let probe = DiveSample(
                            hours: Double((value.location.x - rect.minX) / max(rect.width, 1)) * hourSpan,
                            depthMetres: Double((value.location.y - rect.minY) / max(rect.height, 1)) * frame.depthSpan
                        )
                        if let index = DiveTrace.nearestTraceIndex(
                            to: probe,
                            traces: all.map(\.samples),
                            hourSpan: hourSpan,
                            depthSpan: max(frame.depthSpan, 1)
                        ) {
                            chosen = all[index].trip.id
                        }
                    }
            )
            .accessibilityLabel("Trip depth traces")
        }
    }

    private func place(_ sample: DiveSample, frame: SectionFrame, in rect: CGRect) -> CGPoint {
        DepthSectionGeometry.plot(
            SectionNode(station: "", alongMetres: sample.hours, depthMetres: sample.depthMetres),
            frame: frame,
            in: rect
        )
    }
}

#if DEBUG
#Preview {
    TripDiveTraceScreen(digest: .preview)
        .background(SumplineInk.wetDark)
}
#endif
