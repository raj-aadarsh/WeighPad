import SwiftUI

/// Cool night colours with a mint glow, like a digital scale's display.
enum Theme {
    static let text = Color(hex: 0xEAF6F3)
    static let muted = Color(hex: 0x93AEB4)
    static let mint = Color(hex: 0x5EF2C2)
    static let teal = Color(hex: 0x2EC4B6)
    static let sky = Color(hex: 0x3A9BFF)
    static let indigo = Color(hex: 0x4B4FC9)
    static let amber = Color(hex: 0xFFC15E)
    static let red = Color(hex: 0xFF6B6B)
    static let glow = [mint, teal, sky]
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}
