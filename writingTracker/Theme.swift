import SwiftUI

/// The app's colours and fonts, from the "Look" section of CLAUDE.md.
enum Theme {
    static let background = Color(hex: 0x1C2938)
    static let text = Color(hex: 0xEEF2F6)
    static let prose = Color(hex: 0x4F9FD6)
    static let script = Color(hex: 0xC98A2B)
    static let accent = Color(hex: 0xF0C987)

    /// Typewriter face for project titles and the main time.
    static func typewriter(size: CGFloat) -> Font {
        .custom("American Typewriter", size: size)
    }
}

extension Color {
    /// Makes a colour from a hex number such as 0x1C2938.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Clock-style text for a running timer, such as "0:12:34".
func clockText(_ interval: TimeInterval) -> String {
    Duration.seconds(Int(interval)).formatted(.time(pattern: .hourMinuteSecond))
}
