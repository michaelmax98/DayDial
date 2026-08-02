import SwiftUI
import AppKit

enum DialAccent {
    static let green = Color(red: 0.20, green: 0.78, blue: 0.35)
    static let orange = Color(red: 1.00, green: 0.62, blue: 0.04)
    static let red = Color(red: 1.00, green: 0.27, blue: 0.23)
    static let blue = Color(red: 0.04, green: 0.52, blue: 1.00)

    static func color(forRemaining fraction: Double) -> Color {
        if fraction <= 0 { return .secondary }
        if fraction <= 0.15 { return red }
        if fraction <= 0.4 { return orange }
        return green
    }
}

/// The menu bar dial: a ring showing how much of the day remains, with an
/// optional reading beside it. Rendered offscreen to an NSImage because the
/// status item pipeline mangles live layered views.
struct DialGlyph: View {
    let fractionRemaining: Double
    let secondsRemaining: TimeInterval
    let mode: GlyphMode
    let darkMenuBar: Bool

    private var baseColor: Color { darkMenuBar ? .white : .black }
    private var accent: Color { DialAccent.color(forRemaining: fractionRemaining) }

    var body: some View {
        HStack(spacing: 4) {
            ZStack {
                Circle()
                    .stroke(baseColor.opacity(0.28), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: max(0.02, CGFloat(min(1, fractionRemaining))))
                    .stroke(accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 13, height: 13)

            if let text = readout {
                Text(text)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(baseColor.opacity(0.9))
            }
        }
        .padding(.vertical, 1)
        .padding(.horizontal, 1)
    }

    private var readout: String? {
        switch mode {
        case .ring:
            return nil
        case .time:
            guard fractionRemaining > 0 else { return "done" }
            return DayMath.compactTimeLeft(secondsRemaining)
        case .percent:
            return "\(Int((min(1, max(0, fractionRemaining)) * 100).rounded()))%"
        }
    }

    /// Everything that affects the rendered pixels, cheap to compare. The
    /// ring angle is quantized to 1/300th — invisibly small at 13 pt — and
    /// the accent color band is keyed separately, so the glyph re-renders a
    /// handful of times an hour instead of every second.
    var cacheKey: String {
        let clamped = max(0, min(1, fractionRemaining))
        let ringStep = Int((clamped * 300).rounded())
        let band = fractionRemaining <= 0 ? 0 : (fractionRemaining <= 0.15 ? 1 : (fractionRemaining <= 0.4 ? 2 : 3))
        return "\(mode.rawValue)|\(readout ?? "")|\(ringStep)|\(band)|\(darkMenuBar)"
    }
}

struct MenuBarLabel: View {
    @ObservedObject var ticker: Ticker
    @AppStorage(DefaultsKey.dayMode) private var dayModeRaw = DayMode.waking.rawValue
    @AppStorage(DefaultsKey.glyphMode) private var glyphModeRaw = GlyphMode.time.rawValue
    @AppStorage(DefaultsKey.wakingStartMinutes) private var wakingStart = 7 * 60
    @AppStorage(DefaultsKey.wakingEndMinutes) private var wakingEnd = 23 * 60
    @AppStorage(DefaultsKey.workStartMinutes) private var workStart = 9 * 60
    @AppStorage(DefaultsKey.workEndMinutes) private var workEnd = 17 * 60
    @AppStorage(DefaultsKey.latitude) private var latitude = 37.77
    @AppStorage(DefaultsKey.longitude) private var longitude = -122.42
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let bounds = DayMath.bounds(
            mode: DayMode(rawValue: dayModeRaw) ?? .waking,
            now: ticker.now,
            wakingStart: wakingStart,
            wakingEnd: wakingEnd,
            workStart: workStart,
            workEnd: workEnd,
            latitude: latitude,
            longitude: longitude
        )
        let glyph = DialGlyph(
            fractionRemaining: DayMath.fractionRemaining(now: ticker.now, bounds: bounds),
            secondsRemaining: DayMath.secondsRemaining(now: ticker.now, bounds: bounds),
            mode: GlyphMode(rawValue: glyphModeRaw) ?? .time,
            darkMenuBar: colorScheme == .dark
        )
        if let image = renderedImage(for: glyph) {
            Image(nsImage: image)
        } else {
            glyph
        }
    }

    private final class RenderCache {
        var key = ""
        var image: NSImage?
    }
    private static let cache = RenderCache()

    private func renderedImage(for glyph: DialGlyph) -> NSImage? {
        // Re-render only when the glyph's visible content changed — in time
        // mode that's once a minute, in ring mode a few times an hour.
        let key = glyph.cacheKey
        if key == Self.cache.key, let cached = Self.cache.image {
            return cached
        }
        let renderer = ImageRenderer(content: glyph)
        renderer.scale = max(2, NSScreen.main?.backingScaleFactor ?? 2)
        guard let image = renderer.nsImage else { return nil }
        image.isTemplate = false
        Self.cache.key = key
        Self.cache.image = image
        return image
    }
}
