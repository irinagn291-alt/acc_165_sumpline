import Foundation

public enum CaveReferenceLibrary {
    public static let entries: [CaveReferenceEntry] = [
        .init(id: "g1", title: "BCRA Grade 1", category: "Grades", body: "Sketch from memory; no instruments. Useful only for rough topology."),
        .init(id: "g2", title: "BCRA Grade 2", category: "Grades", body: "Magnetic bearings estimated; distances paced. Horizontal accuracy low."),
        .init(id: "g3a", title: "BCRA Grade 3a", category: "Grades", body: "Hand-held instruments; tape ±0.5 m; compass ±5°; clino ±5°."),
        .init(id: "g3b", title: "BCRA Grade 3b", category: "Grades", body: "As 3a with better control of station naming and loop awareness."),
        .init(id: "g4a", title: "BCRA Grade 4a", category: "Grades", body: "Tripod or carefully braced instruments; tape ±0.1 m; compass ±2°."),
        .init(id: "g4b", title: "BCRA Grade 4b", category: "Grades", body: "Grade 4 technique with backsights or independent checks."),
        .init(id: "g5a", title: "BCRA Grade 5a", category: "Grades", body: "Calibrated instruments; tape ±0.05 m; compass/clino ±1°."),
        .init(id: "g5b", title: "BCRA Grade 5b", category: "Grades", body: "Grade 5 with backsights and documented calibration."),
        .init(id: "g5c", title: "BCRA Grade 5c", category: "Grades", body: "Highest conventional grade: braced instruments, backsights, tight loops."),
        .init(id: "g6x", title: "BCRA Grade 6X", category: "Grades", body: "Extended / experimental grades using electronic total stations or LIDAR."),
        .init(id: "sym-station", title: "Station symbol", category: "Symbols", body: "A filled circle marks a survey station; label with the station name nearby."),
        .init(id: "sym-pitch", title: "Pitch / pitch head", category: "Symbols", body: "A V or double bar marks a vertical pitch on plan and elevation."),
        .init(id: "sym-stream", title: "Stream arrow", category: "Symbols", body: "An arrow along the passage shows observed water flow direction."),
        .init(id: "cal", title: "Instrument calibration", category: "Procedure", body: "Compare tape against a known baseline; swing compass on a known bearing; zero clino on a level line."),
        .init(id: "knot-fig8", title: "Figure-of-eight", category: "Rigging", body: "Primary tie-in knot for rope access; easy to inspect and dress."),
        .init(id: "knot-alpine", title: "Alpine butterfly", category: "Rigging", body: "Mid-rope loop for rebelays and deviations; holds in either direction.")
    ]
}
