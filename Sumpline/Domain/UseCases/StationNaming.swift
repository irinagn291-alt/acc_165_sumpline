import Foundation

/// Station names run as a letter series plus a number: A1, A2, S1. This continues a series.
public enum StationNaming {
    public static func next(after station: String, taken: Set<String>) -> String {
        let trailingDigits = String(station.reversed().prefix { $0.isNumber }.reversed())
        let series = String(station.dropLast(trailingDigits.count))
        let base = series.isEmpty ? "A" : series
        var number = (Int(trailingDigits) ?? 0) + 1
        while taken.contains(base + String(number)) {
            number += 1
        }
        return base + String(number)
    }
}
