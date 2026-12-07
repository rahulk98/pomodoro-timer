import AppKit
import PomodoroCore
import SwiftUI

public struct MenuBarLabel: View {
    @Environment(PomodoroModel.self) private var model

    public init() {}

    public var body: some View {
        glyph
            .accessibilityLabel(accessibilityText)
    }

    private var glyph: Image {
        switch model.runState {
        case .idle:
            Image(systemName: "timer")
        case .running, .paused:
            Image(nsImage: MenuBarGlyph.image(for: MenuBarGlyph.Key(
                paused: model.runState == .paused,
                progressStep: MenuBarGlyph.step(model.progress),
                time: model.settings.showTimeInMenuBar ? model.formattedRemaining : nil
            )))
        }
    }

    private var accessibilityText: String {
        switch model.runState {
        case .idle: "Pomodoro, \(model.kind.title), ready"
        case .running: "Pomodoro, \(model.kind.title), \(model.formattedRemaining) remaining"
        case .paused: "Pomodoro, \(model.kind.title), paused, \(model.formattedRemaining) remaining"
        }
    }
}

@MainActor
enum MenuBarGlyph {
    struct Key: Equatable {
        let paused: Bool
        let progressStep: Int
        let time: String?
    }

    static let steps = 120
    static let ringSize: CGFloat = 16
    static let height: CGFloat = 16
    static let gap: CGFloat = 5
    static let lineWidth: CGFloat = 1.8

    private static var cached: (key: Key, image: NSImage)?

    static func step(_ progress: Double) -> Int {
        Int((min(max(progress, 0), 1) * Double(steps)).rounded())
    }

    static func image(for key: Key) -> NSImage {
        if let cached, cached.key == key { return cached.image }
        let image = draw(key)
        cached = (key, image)
        return image
    }

    private static func font() -> NSFont {
        NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
    }

    private static func textWidth(for time: String) -> CGFloat {
        let widest = String(time.map { $0.isNumber ? "0" : $0 })
        return ceil((widest as NSString).size(withAttributes: [.font: font()]).width)
    }

    private static func draw(_ key: Key) -> NSImage {
        let fraction = CGFloat(key.progressStep) / CGFloat(steps)
        let textWidth = key.time.map(textWidth(for:)) ?? 0
        let width = ringSize + (key.time == nil ? 0 : gap + textWidth)
        let font = font()
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            let ringRect = NSRect(x: 0, y: (rect.height - ringSize) / 2, width: ringSize, height: ringSize)
            NSColor.black.withAlphaComponent(0.3).setStroke()
            ringPath(in: ringRect, from: 90, to: 90 - 360).stroke()
            NSColor.black.setStroke()
            if fraction > 0 {
                ringPath(in: ringRect, from: 90, to: 90 - 360 * fraction).stroke()
            }
            if key.paused {
                NSColor.black.setFill()
                for offset: CGFloat in [-1.75, 1.75] {
                    let bar = NSRect(x: ringRect.midX + offset - 0.8, y: ringRect.midY - 2.5, width: 1.6, height: 5)
                    NSBezierPath(roundedRect: bar, xRadius: 0.8, yRadius: 0.8).fill()
                }
            }
            if let time = key.time {
                let baseline = ((rect.height - font.capHeight) / 2).rounded()
                (time as NSString).draw(
                    at: NSPoint(x: ringSize + gap, y: baseline + font.descender),
                    withAttributes: [.font: font, .foregroundColor: NSColor.black]
                )
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func ringPath(in rect: NSRect, from start: CGFloat, to end: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        path.appendArc(
            withCenter: NSPoint(x: rect.midX, y: rect.midY),
            radius: (rect.width - lineWidth) / 2 - 0.5,
            startAngle: start,
            endAngle: end,
            clockwise: true
        )
        path.lineWidth = lineWidth
        path.lineCapStyle = .round
        return path
    }
}
