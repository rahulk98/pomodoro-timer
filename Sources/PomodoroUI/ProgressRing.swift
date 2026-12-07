import PomodoroCore
import SwiftUI

public struct ProgressRing: View {
    let progress: Double
    let kind: SessionKind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(progress: Double, kind: SessionKind) {
        self.progress = progress
        self.kind = kind
    }

    public var body: some View {
        RingDrawing(progress: progress.clamped, kind: kind)
            .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: progress)
            .animation(reduceMotion ? nil : .smooth, value: kind)
            .accessibilityElement()
            .accessibilityLabel("Progress")
            .accessibilityValue(Text(progress.clamped, format: .percent.precision(.fractionLength(0))))
    }
}

private struct RingDrawing: View, Animatable {
    var progress: Double
    let kind: SessionKind
    @Environment(\.colorScheme) private var colorScheme

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            let diameter = min(proxy.size.width, proxy.size.height)
            let lineWidth = max(diameter * 0.055, 6)
            let radius = (diameter - lineWidth) / 2
            let isDark = colorScheme == .dark
            let angle = 2 * Double.pi * progress
            let head = kind.accent.mix(with: kind.headColor, by: progress, in: .device)
            ZStack {
                Circle()
                    .stroke(kind.accent.opacity(isDark ? 0.2 : 0.14), lineWidth: lineWidth)
                if progress > 0 {
                    ZStack {
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(
                                AngularGradient(gradient: kind.gradient, center: .center, startAngle: .zero, endAngle: .degrees(360)),
                                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                        Circle()
                            .fill(kind.accent)
                            .frame(width: lineWidth, height: lineWidth)
                            .offset(y: -radius)
                    }
                    .shadow(color: isDark ? kind.accent.opacity(0.55) : .clear, radius: lineWidth * 0.7)
                    Circle()
                        .fill(head)
                        .frame(width: lineWidth, height: lineWidth)
                        .shadow(color: .black.opacity(isDark ? 0.35 : 0.15), radius: lineWidth * 0.1)
                        .shadow(color: isDark ? head.opacity(0.8) : .clear, radius: lineWidth * 0.5)
                        .offset(x: radius * sin(angle), y: -radius * cos(angle))
                }
            }
            .padding(lineWidth / 2)
            .frame(width: diameter, height: diameter)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct CompletionCelebration<Trigger: Equatable & Sendable>: ViewModifier {
    let trigger: Trigger
    let kind: SessionKind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.keyframeAnimator(initialValue: CelebrationFrame(), trigger: trigger) { content, frame in
                content
                    .blur(radius: frame.contentFade * 6)
                    .opacity(1 - frame.contentFade * 0.7)
                    .scaleEffect(frame.scale)
                    .overlay {
                        GeometryReader { proxy in
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: min(proxy.size.width, proxy.size.height) * 0.3, weight: .semibold))
                                .foregroundStyle(.white, kind.accent)
                                .scaleEffect(frame.checkScale)
                                .opacity(frame.checkOpacity)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    SpringKeyframe(1.05, duration: 0.25, spring: .snappy)
                    SpringKeyframe(1, duration: 0.55, spring: .bouncy)
                }
                KeyframeTrack(\.checkScale) {
                    SpringKeyframe(1, duration: 0.3, spring: .bouncy(extraBounce: 0.2))
                    LinearKeyframe(1, duration: 0.3)
                    CubicKeyframe(0.8, duration: 0.25)
                }
                KeyframeTrack(\.contentFade) {
                    CubicKeyframe(1, duration: 0.15)
                    LinearKeyframe(1, duration: 0.45)
                    CubicKeyframe(0, duration: 0.3)
                }
                KeyframeTrack(\.checkOpacity) {
                    LinearKeyframe(1, duration: 0.12)
                    LinearKeyframe(1, duration: 0.48)
                    CubicKeyframe(0, duration: 0.25)
                }
            }
        }
    }
}

struct CelebrationFrame {
    var scale: Double = 1
    var checkScale: Double = 0.4
    var checkOpacity: Double = 0
    var contentFade: Double = 0
}

extension View {
    public func sessionCompletion(trigger: some Equatable & Sendable, kind: SessionKind) -> some View {
        modifier(CompletionCelebration(trigger: trigger, kind: kind))
    }
}

extension Double {
    var clamped: Double { Swift.min(Swift.max(self, 0), 1) }
}
