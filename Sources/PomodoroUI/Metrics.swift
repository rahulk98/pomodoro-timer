import SwiftUI

public enum Spacing {
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 12
    public static let l: CGFloat = 16
    public static let xl: CGFloat = 24
}

public enum Radius {
    public static let large: CGFloat = 16
}

public enum TimerDigitSize {
    case hero, panel
}

extension Font {
    public static func timerDigits(_ size: TimerDigitSize) -> Font {
        switch size {
        case .hero: .system(size: 64, weight: .light, design: .rounded).monospacedDigit()
        case .panel: .system(size: 36, weight: .regular, design: .rounded).monospacedDigit()
        }
    }
}
