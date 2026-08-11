import SwiftUI

struct LegSightingScreen: View {
    let container: SumContainer
    let digest: SurveyDigest
    let onSaved: () -> Void

    @State private var compass = 118.0
    @State private var clino = -22.0
    @State private var tape = 12.0
    @State private var fromStation = ""
    @State private var toStation = ""
    @State private var status: String?
    @State private var dialling: Dial?

    private enum Dial {
        case rose
        case arc
    }

    var body: some View {
        VStack(spacing: 12) {
            dial
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            SumplineReadout(entries: [
                .init(label: "Compass", value: String(format: "%.0f°", compass)),
                .init(label: "Clino", value: String(format: "%+.0f°", clino)),
                .init(label: "Tape", value: String(format: "%.1f m", tape)),
                .init(
                    label: "Backsight",
                    value: String(
                        format: "%.0f° / %+.0f°",
                        CompassDial.expectedBacksight(compassDegrees: compass, clinoDegrees: clino).compass,
                        CompassDial.expectedBacksight(compassDegrees: compass, clinoDegrees: clino).clino
                    ),
                    accent: SumplineInk.terminus
                )
            ])
            entryRow
            if let status {
                Text(status)
                    .font(SumplineFace.banner(11))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.55))
            }
        }
        .padding(.bottom, 14)
        .onAppear(perform: prefillStations)
    }

    private var dial: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let centre = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 26
            Canvas { context, _ in
                drawRose(in: context, centre: centre, radius: radius)
                drawArc(in: context, centre: centre, radius: radius)
                drawSight(in: context, centre: centre, radius: radius)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dial = dialling ?? pick(value.startLocation, centre: centre, radius: radius)
                        dialling = dial
                        switch dial {
                        case .rose:
                            compass = CompassDial.snap(
                                CompassDial.bearing(at: value.location, centre: centre),
                                to: 1
                            )
                        case .arc:
                            clino = CompassDial.snap(
                                CompassDial.clino(at: value.location, centre: centre),
                                to: 1
                            )
                        }
                    }
                    .onEnded { _ in dialling = nil }
            )
            .accessibilityLabel("Compass rose and clino arc")
        }
    }

    private var entryRow: some View {
        HStack(spacing: 10) {
            stationField("From", text: $fromStation)
            stationField("To", text: $toStation)
            HStack(spacing: 0) {
                Button {
                    tape = max(0.5, tape - 0.5)
                } label: {
                    Text("\u{2212}").frame(width: 26, height: 30)
                }
                TextField("Tape", value: $tape, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(SumplineFace.figure(13))
                    .frame(width: 46)
                Button {
                    tape += 0.5
                } label: {
                    Text("+").frame(width: 26, height: 30)
                }
            }
            .font(SumplineFace.figure(13))
            .foregroundStyle(SumplineInk.limestone)
            .background(SumplineInk.segmentEdge.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.panel))
            Button {
                Task { await record() }
            } label: {
                Text("SIGHT")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.7)
                    .foregroundStyle(SumplineInk.wetDark)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(SumplineInk.limestone)
                    .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.panel))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
    }

    private func stationField(_ label: String, text: Binding<String>) -> some View {
        TextField(label, text: text)
            .font(SumplineFace.figure(13))
            .foregroundStyle(SumplineInk.chalk)
            .multilineTextAlignment(.center)
            .frame(width: 54, height: 30)
            .background(SumplineInk.segmentEdge.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: SumplineRadius.panel))
            .autocorrectionDisabled()
            .textInputAutocapitalization(.characters)
    }

    private func pick(_ point: CGPoint, centre: CGPoint, radius: CGFloat) -> Dial {
        let distance = hypot(point.x - centre.x, point.y - centre.y)
        return distance > radius * 0.62 ? .rose : .arc
    }

    private func drawRose(in context: GraphicsContext, centre: CGPoint, radius: CGFloat) {
        let ring = Path(ellipseIn: CGRect(
            x: centre.x - radius,
            y: centre.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        context.stroke(ring, with: .color(SumplineInk.segmentEdge), lineWidth: 1)

        for degrees in stride(from: 0, to: 360, by: 10) {
            let major = degrees % 30 == 0
            let outer = CompassDial.spokeEnd(bearingDegrees: Double(degrees), centre: centre, radius: radius)
            let inner = CompassDial.spokeEnd(
                bearingDegrees: Double(degrees),
                centre: centre,
                radius: radius - (major ? 10 : 5)
            )
            var tick = Path()
            tick.move(to: inner)
            tick.addLine(to: outer)
            context.stroke(
                tick,
                with: .color(SumplineInk.gridline.opacity(major ? 1 : 0.6)),
                lineWidth: major ? 1.4 : 1
            )
            if major {
                let label = Text("\(degrees)")
                    .font(SumplineFace.figure(8))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.35))
                let seat = CompassDial.spokeEnd(
                    bearingDegrees: Double(degrees),
                    centre: centre,
                    radius: radius + 11
                )
                context.draw(context.resolve(label), at: seat)
            }
        }
    }

    private func drawArc(in context: GraphicsContext, centre: CGPoint, radius: CGFloat) {
        let arcRadius = radius * 0.52
        var arc = Path()
        arc.addArc(
            center: centre,
            radius: arcRadius,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: false
        )
        context.stroke(arc, with: .color(SumplineInk.gridline), lineWidth: 1)
        for degrees in stride(from: -90.0, through: 90.0, by: 30.0) {
            let outer = CompassDial.arcEnd(clinoDegrees: degrees, centre: centre, radius: arcRadius)
            let inner = CompassDial.arcEnd(clinoDegrees: degrees, centre: centre, radius: arcRadius - 6)
            var tick = Path()
            tick.move(to: inner)
            tick.addLine(to: outer)
            context.stroke(tick, with: .color(SumplineInk.gridline), lineWidth: 1)
        }
        let pointer = CompassDial.arcEnd(clinoDegrees: clino, centre: centre, radius: arcRadius)
        var needle = Path()
        needle.move(to: centre)
        needle.addLine(to: pointer)
        context.stroke(
            needle,
            with: .color(SumplineInk.terminus),
            style: StrokeStyle(lineWidth: 2, lineCap: .round)
        )
        let knob = Path(ellipseIn: CGRect(x: pointer.x - 5, y: pointer.y - 5, width: 10, height: 10))
        context.fill(knob, with: .color(SumplineInk.terminus))
    }

    private func drawSight(in context: GraphicsContext, centre: CGPoint, radius: CGFloat) {
        let head = CompassDial.spokeEnd(bearingDegrees: compass, centre: centre, radius: radius)
        var shot = Path()
        shot.move(to: centre)
        shot.addLine(to: head)
        context.stroke(
            shot,
            with: .color(SumplineInk.limestone),
            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
        )
        let grip = Path(ellipseIn: CGRect(x: head.x - 7, y: head.y - 7, width: 14, height: 14))
        context.fill(grip, with: .color(SumplineInk.wetDark))
        context.stroke(grip, with: .color(SumplineInk.limestone), lineWidth: 2)
        let hub = Path(ellipseIn: CGRect(x: centre.x - 3.5, y: centre.y - 3.5, width: 7, height: 7))
        context.fill(hub, with: .color(SumplineInk.limestone))
    }

    private func prefillStations() {
        guard fromStation.isEmpty else { return }
        let terminus = digest.terminus?.station ?? "A1"
        fromStation = terminus
        toStation = StationNaming.next(after: terminus, taken: Set(digest.stationNames))
    }

    private func record() async {
        let from = fromStation.trimmingCharacters(in: .whitespaces).uppercased()
        let to = toStation.trimmingCharacters(in: .whitespaces).uppercased()
        guard !from.isEmpty, !to.isEmpty, from != to else {
            status = "Give the leg two different station names."
            return
        }
        guard let trip = digest.trips.last else {
            status = "No trip to file this leg under."
            return
        }
        let backsight = CompassDial.expectedBacksight(compassDegrees: compass, clinoDegrees: clino)
        let leg = SurveyLeg(
            tripId: trip.id,
            fromStation: from,
            toStation: to,
            tapeMetres: tape,
            compassDegrees: compass,
            clinoDegrees: clino,
            backsightCompass: backsight.compass,
            backsightClino: backsight.clino
        )
        do {
            try await container.legRepository.save(leg)
            status = "Filed \(from)\u{2192}\(to) under \(trip.title)."
            fromStation = to
            toStation = StationNaming.next(after: to, taken: Set(digest.stationNames).union([to]))
            onSaved()
        } catch {
            status = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview {
    LegSightingScreen(container: .preview(), digest: .preview, onSaved: {})
        .background(SumplineInk.wetDark)
}
#endif
