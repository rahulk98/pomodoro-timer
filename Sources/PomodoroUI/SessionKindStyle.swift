import AppKit
import PomodoroCore
import SwiftUI

extension SessionKind {
    public var accent: Color {
        switch self {
        case .focus: Color(light: 0x1F5FE0, dark: 0x4C8DFF)
        case .shortBreak: Color(light: 0x1E9E4A, dark: 0x3DD66C)
        case .longBreak: Color(light: 0x8A3FE0, dark: 0xB27CFF)
        }
    }

    public var gradient: Gradient {
        Gradient(colors: [accent, headColor])
    }

    public var symbolName: String {
        switch self {
        case .focus: "brain.head.profile.fill"
        case .shortBreak: "cup.and.saucer.fill"
        case .longBreak: "sofa.fill"
        }
    }

    var headColor: Color {
        switch self {
        case .focus: Color(light: 0x5AA2FF, dark: 0x8CC0FF)
        case .shortBreak: Color(light: 0x5BD47A, dark: 0x8EF0A4)
        case .longBreak: Color(light: 0xB67CFF, dark: 0xD6B4FF)
        }
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
