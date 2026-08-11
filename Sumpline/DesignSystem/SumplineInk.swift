import SwiftUI

/// Limestone blue on wet dark. Every hex here is fixed by the Sumpline prototype.
enum SumplineInk {
    static let wetDark = packed(0x14_16_1B)
    static let chalk = packed(0xC9_D1_D9)
    static let limestone = packed(0x7F_B2_E5)
    static let sidePassage = packed(0x4E_7C_A8)
    static let terminus = packed(0xE5_A1_5A)
    static let gridline = packed(0x23_28_30)
    static let segmentEdge = packed(0x2C_31_3A)

    private static func packed(_ value: UInt32) -> Color {
        Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

/// The one radius scale Sumpline uses.
enum SumplineRadius {
    static let segment: CGFloat = 8
    static let panel: CGFloat = 8
}

enum SumplineFace {
    static func caveName(_ size: CGFloat = 25) -> Font {
        .system(size: size, weight: .bold)
    }

    static func banner(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .regular)
    }

    static func figure(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }

    static func figureBold(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .monospaced)
    }
}
