import SwiftUI

/// Warm stage colours: saffron, coral and deep maroon, with rosewood and brass.
enum Theme {
    static let cream = Color(hex: 0xF7E9D3)
    static let muted = Color(hex: 0xC2A795)
    static let saffron = Color(hex: 0xFFB547)
    static let coral = Color(hex: 0xF06A3A)
    static let crimson = Color(hex: 0xC2304F)
    static let maroon = Color(hex: 0x8E1F3E)
    static let brass = Color(hex: 0xD9A74A)
    static let flame = [saffron, coral, crimson]
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}
