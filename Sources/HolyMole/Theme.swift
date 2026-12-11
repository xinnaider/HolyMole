import AppKit
import SwiftUI

/// Direction 01 · Obsidian Silk — velvety charcoal, crisp silver, warm champagne amber, zero neon.
enum Theme {
    static let bg = Color(hex: 0x0D0E11)
    static let sidebar = Color(hex: 0x101115)
    static let panel = Color(hex: 0x15171C)
    static let panelTop = Color(hex: 0x191B22)
    static let panelBottom = Color(hex: 0x13151A)
    static let elevated = Color(hex: 0x1D2028)

    static let line = Color.white.opacity(0.075)
    static let lineHi = Color.white.opacity(0.14)
    static let sheen = Color.white.opacity(0.06)
    static let track = Color.white.opacity(0.075)

    static let fg = Color(hex: 0xECEEF2)
    static let fg2 = Color(hex: 0x8E93A0)
    static let fg3 = Color(hex: 0x575C68)

    static let warn = Color(hex: 0xD99B52)
    static let ok = Color(hex: 0xD6DAE2)

    static var silkCardGradient: LinearGradient {
        LinearGradient(
            colors: [panelTop, panelBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let postScriptName: String
        switch weight {
        case .semibold: postScriptName = "PaperMono-SemiBold"
        case .bold, .heavy, .black: postScriptName = "PaperMono-Bold"
        case .medium: postScriptName = "PaperMono-Medium"
        case .light, .thin, .ultraLight: postScriptName = "PaperMono-Light"
        default: postScriptName = "PaperMono-Regular"
        }

        if NSFont(name: postScriptName, size: size) != nil {
            return .custom(postScriptName, size: size).monospacedDigit()
        }
        return .system(size: size, weight: weight, design: .monospaced).monospacedDigit()
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
