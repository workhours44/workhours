import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0,
                  opacity: 1.0)
    }

    static let appBg = Color(hex: 0x0B0E0C)
    static let cardBg = Color(hex: 0x141A16)
    static let cardBg2 = Color(hex: 0x1A231D)
    static let accent = Color(hex: 0x22D07A)
    static let accentDim = Color(hex: 0x129A55)
    static let textDim = Color(hex: 0x8A948D)
}

func fmtNum(_ v: Double) -> String {
    if abs(v - v.rounded()) < 0.005 {
        return String(format: "%.0f", v)
    }
    var s = String(format: "%.2f", v)
    while s.hasSuffix("0") { s.removeLast() }
    if s.hasSuffix(".") { s.removeLast() }
    return s
}

func fmtSigned(_ v: Double) -> String {
    if v > 0 { return "+" + fmtNum(v) }
    if v < 0 { return fmtNum(v) }
    return "0"
}
