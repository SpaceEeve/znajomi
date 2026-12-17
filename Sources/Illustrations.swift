import SwiftUI

// MARK: - Kształty bazowe

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let cx = rect.midX
        let cy = rect.midY - w * 0.03
        var p = Path()
        p.move(to: CGPoint(x: cx, y: cy + w * 0.38))
        p.addCurve(to: CGPoint(x: cx - w * 0.5, y: cy - w * 0.08),
                   control1: CGPoint(x: cx - w * 0.12, y: cy + w * 0.25),
                   control2: CGPoint(x: cx - w * 0.5, y: cy + w * 0.12))
        p.addCurve(to: CGPoint(x: cx, y: cy - w * 0.22),
                   control1: CGPoint(x: cx - w * 0.5, y: cy - w * 0.38),
                   control2: CGPoint(x: cx - w * 0.12, y: cy - w * 0.38))
        p.addCurve(to: CGPoint(x: cx + w * 0.5, y: cy - w * 0.08),
                   control1: CGPoint(x: cx + w * 0.12, y: cy - w * 0.38),
                   control2: CGPoint(x: cx + w * 0.5, y: cy - w * 0.38))
        p.addCurve(to: CGPoint(x: cx, y: cy + w * 0.38),
                   control1: CGPoint(x: cx + w * 0.5, y: cy + w * 0.12),
                   control2: CGPoint(x: cx + w * 0.12, y: cy + w * 0.25))
        p.closeSubpath()
        return p
    }
}

struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: c)
        return p
    }
}

struct WaveShape: Shape {
    var amplitude: CGFloat = 20
    var frequency: CGFloat = 1.2
    var phase: CGFloat = 0
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let steps = 60
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let x = rect.minX + t * rect.width
            let y = rect.midY + sin(t * .pi * 2 * frequency + phase) * amplitude
            if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
        }
        return p
    }
}

struct ArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.move(to: CGPoint(x: rect.maxX - rect.height * 0.9, y: rect.midY - rect.height * 0.45))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX - rect.height * 0.9, y: rect.midY + rect.height * 0.45))
        return p
    }
}

/// Szklane serce używane w logo i ilustracjach.
struct GlassHeart: View {
    var width: CGFloat
    var tint: Color = Color(hex: 0xFF96C8)
    var body: some View {
        let h = width * 0.72
        ZStack {
            HeartShape()
                .fill(LinearGradient(colors: [Color.white.opacity(0.93), tint.opacity(0.82), Color(hex: 0xB078FF).opacity(0.85)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse().fill(Color.white.opacity(0.40))
                .frame(width: width * 0.34, height: width * 0.17)
                .offset(x: -width * 0.21, y: -width * 0.275)
                .mask(HeartShape().frame(width: width, height: h))
            HeartShape().stroke(Color.white.opacity(0.78), lineWidth: max(1, width * 0.012))
        }
        .frame(width: width, height: h)
        .shadow(color: tint.opacity(0.45), radius: width * 0.12, y: width * 0.04)
    }
}

// MARK: - Logo aplikacji

struct AppLogoView: View {
    var size: CGFloat = 120
    var rounded = true

    private let stars: [CGPoint] = [
        CGPoint(x: -60, y: -54), CGPoint(x: -38, y: -74), CGPoint(x: -2, y: -82), CGPoint(x: 40, y: -72),
        CGPoint(x: 78, y: -78), CGPoint(x: 90, y: -36), CGPoint(x: -78, y: 10), CGPoint(x: -64, y: 62), CGPoint(x: 72, y: 58)
    ]

    var body: some View {
        ZStack { design.frame(width: 200, height: 200).scaleEffect(size / 200) }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: rounded ? size * 0.225 : 0, style: .continuous))
    }

    private var design: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xFF8FB1), Color(hex: 0x965AE1), Color(hex: 0x1C164A)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Group {
                Circle().fill(RadialGradient(colors: [Color(hex: 0xFF78B9, alpha: 0.7), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240).offset(x: -60, y: -62)
                Circle().fill(RadialGradient(colors: [Color(hex: 0x8C6EFF, alpha: 0.55), .clear], center: .center, startRadius: 0, endRadius: 100))
                    .frame(width: 200, height: 200).offset(x: 68, y: -55)
                Circle().fill(RadialGradient(colors: [Color(hex: 0x4638C8, alpha: 0.5), .clear], center: .center, startRadius: 0, endRadius: 110))
                    .frame(width: 220, height: 220).offset(x: 58, y: 80)
            }
            Path { p in
                for (a, b) in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (6, 7), (7, 8)] {
                    p.move(to: CGPoint(x: 100 + stars[a].x, y: 100 + stars[a].y))
                    p.addLine(to: CGPoint(x: 100 + stars[b].x, y: 100 + stars[b].y))
                }
            }
            .stroke(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            ForEach(0..<stars.count, id: \.self) { i in
                Circle().fill(Color.white).frame(width: 3 + CGFloat(i % 3), height: 3 + CGFloat(i % 3))
                    .shadow(color: .white.opacity(0.8), radius: 4)
                    .offset(x: stars[i].x, y: stars[i].y)
            }
            GlassHeart(width: 109, tint: Color(hex: 0xFF96C8)).offset(x: -2, y: 14)
            GlassHeart(width: 43, tint: Color(hex: 0xFFBE96)).offset(x: 50, y: -36)
            SparkleShape().fill(Color.white.opacity(0.95)).frame(width: 18, height: 18).offset(x: -52, y: -14)
            SparkleShape().fill(Color.white.opacity(0.85)).frame(width: 13, height: 13).offset(x: 58, y: 18)
            SparkleShape().fill(Color.white.opacity(0.75)).frame(width: 10, height: 10).offset(x: -34, y: 60)
        }
    }
}

// MARK: - Ilustracje pustych stanów

enum EmptyKind { case friends, search, timeline, gifts, loans }

struct EmptyStateIllustration: View {
    let kind: EmptyKind
    var tint: Color = Color(hex: 0xFF6FA5)
    var size: CGFloat = 170
    @State private var up = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack { art.frame(width: 100, height: 100).scaleEffect(size / 100) }
            .frame(width: size, height: size)
            .offset(y: up ? -6 : 6)
            .animation(reduceMotion ? nil : .easeInOut(duration: 2.4).repeatForever(autoreverses: true), value: up)
            .onAppear { up = true }
    }

    @ViewBuilder private var art: some View {
        switch kind {
        case .friends: friendsArt
        case .search: searchArt
        case .timeline: timelineArt
        case .gifts: giftsArt
        case .loans: loansArt
        }
    }

    private var halo: some View {
        Circle().fill(RadialGradient(colors: [tint.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 50))
            .frame(width: 100, height: 100)
    }

    private var friendsArt: some View {
        ZStack {
            halo
            Ellipse().stroke(tint.opacity(0.45), style: StrokeStyle(lineWidth: 1.4, dash: [3, 4]))
                .frame(width: 88, height: 34).rotationEffect(.degrees(-22))
            Ellipse().stroke(Color(hex: 0xA678F0).opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [2, 4]))
                .frame(width: 62, height: 62)
            GlassHeart(width: 40, tint: tint)
            Circle().fill(Color(hex: 0xA678F0)).frame(width: 11, height: 11).offset(x: 40, y: -12)
            Circle().fill(Color(hex: 0x3DDBB0)).frame(width: 8, height: 8).offset(x: -38, y: 14)
            Circle().fill(Color(hex: 0xFF9A4D)).frame(width: 9, height: 9).offset(x: 20, y: 30)
            SparkleShape().fill(Color.white.opacity(0.9)).frame(width: 12, height: 12).offset(x: -30, y: -34)
            SparkleShape().fill(tint.opacity(0.9)).frame(width: 9, height: 9).offset(x: 34, y: 34)
        }
    }

    private var searchArt: some View {
        ZStack {
            halo
            Capsule().fill(tint).frame(width: 8, height: 30).rotationEffect(.degrees(-45)).offset(x: 24, y: 26)
            Circle().fill(Color.white.opacity(0.22)).frame(width: 52, height: 52).offset(x: -6, y: -6)
            Circle().stroke(LinearGradient(colors: [tint, Color(hex: 0xA678F0)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 6)
                .frame(width: 52, height: 52).offset(x: -6, y: -6)
            SparkleShape().fill(Color.white.opacity(0.9)).frame(width: 14, height: 14).offset(x: -16, y: -16)
            SparkleShape().fill(tint.opacity(0.8)).frame(width: 9, height: 9).offset(x: 34, y: -30)
        }
    }

    private var timelineArt: some View {
        ZStack {
            halo
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.18)).frame(width: 66, height: 74)
            RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(tint.opacity(0.7), lineWidth: 2).frame(width: 66, height: 74)
            Capsule().fill(tint).frame(width: 66, height: 16).offset(y: -29).mask(RoundedRectangle(cornerRadius: 16, style: .continuous).frame(width: 66, height: 74))
            Capsule().fill(tint.opacity(0.4)).frame(width: 2, height: 40).offset(x: -16, y: 8)
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(i == 0 ? tint : Color.white.opacity(0.85)).frame(width: 8, height: 8).offset(x: -16, y: -6 + CGFloat(i) * 16)
                Capsule().fill(Color.white.opacity(0.6)).frame(width: 22, height: 4).offset(x: 8, y: -6 + CGFloat(i) * 16)
            }
            SparkleShape().fill(Color.white.opacity(0.9)).frame(width: 13, height: 13).offset(x: 36, y: -34)
        }
    }

    private var giftsArt: some View {
        ZStack {
            halo
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: [tint, Color(hex: 0xA678F0)], startPoint: .top, endPoint: .bottom))
                .frame(width: 58, height: 40).offset(y: 14)
            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(tint.opacity(0.9)).frame(width: 66, height: 17).offset(y: -9)
            Rectangle().fill(Color.white.opacity(0.85)).frame(width: 9, height: 57).offset(y: 5)
            Ellipse().stroke(Color.white.opacity(0.9), lineWidth: 4).frame(width: 22, height: 14).rotationEffect(.degrees(-25)).offset(x: -11, y: -23)
            Ellipse().stroke(Color.white.opacity(0.9), lineWidth: 4).frame(width: 22, height: 14).rotationEffect(.degrees(25)).offset(x: 11, y: -23)
            SparkleShape().fill(Color.white.opacity(0.9)).frame(width: 14, height: 14).offset(x: 36, y: -26)
            SparkleShape().fill(tint.opacity(0.9)).frame(width: 9, height: 9).offset(x: -38, y: -8)
        }
    }

    private var loansArt: some View {
        ZStack {
            halo
            coin.offset(x: -16, y: 10)
            coin.offset(x: 14, y: 14)
            ArrowShape().stroke(Color.white.opacity(0.92), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                .frame(width: 42, height: 12).offset(y: -22)
            ArrowShape().stroke(tint, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                .frame(width: 42, height: 12).rotationEffect(.degrees(180)).offset(y: -36)
        }
    }

    private var coin: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFE39A), Color(hex: 0xFFB347)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().stroke(Color.white.opacity(0.6), lineWidth: 2).padding(5)
            SparkleShape().fill(Color.white.opacity(0.85)).frame(width: 14, height: 14)
        }.frame(width: 38, height: 38)
    }
}

// MARK: - Ekran blokady

struct LockIllustration: View {
    var tint: Color
    var size: CGFloat = 190
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle().stroke(tint.opacity(0.5), lineWidth: 2)
                    .frame(width: size * 0.62, height: size * 0.62)
                    .scaleEffect(pulse ? 1.55 + CGFloat(i) * 0.25 : 1)
                    .opacity(pulse ? 0 : 0.8)
                    .animation(reduceMotion ? nil : .easeOut(duration: 2.8).repeatForever(autoreverses: false).delay(Double(i) * 0.8), value: pulse)
            }
            Circle().fill(RadialGradient(colors: [tint.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: size * 0.55))
                .frame(width: size, height: size)
            Circle().fill(.ultraThinMaterial).frame(width: size * 0.62, height: size * 0.62)
                .overlay(Circle().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.8), Color.white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2))
            lock.scaleEffect(size / 190)
        }
        .frame(width: size, height: size)
        .onAppear { pulse = true }
    }

    private var lock: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 8).frame(width: 40, height: 54).offset(y: -22)
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient(colors: [tint, tint.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                .frame(width: 62, height: 48).offset(y: 6)
            RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.6), lineWidth: 1.5).frame(width: 62, height: 48).offset(y: 6)
            Circle().fill(Color.white.opacity(0.95)).frame(width: 10, height: 10).offset(y: 3)
            Capsule().fill(Color.white.opacity(0.95)).frame(width: 4, height: 12).offset(y: 12)
        }
    }
}

// MARK: - Ozdoby karty „Paszport przyjaźni”

struct PassportDecor: View {
    var accent: Color
    var style: CardStyle

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                WaveShape(amplitude: 26, frequency: 1.1, phase: 0)
                    .stroke(LinearGradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.45), Color.white.opacity(0.0)], startPoint: .leading, endPoint: .trailing), lineWidth: 18)
                    .frame(width: w * 1.2, height: 80).offset(y: -h * 0.36)
                WaveShape(amplitude: 20, frequency: 1.6, phase: 1.4)
                    .stroke(LinearGradient(colors: [accent.opacity(0.0), accent.opacity(0.55), accent.opacity(0.0)], startPoint: .leading, endPoint: .trailing), lineWidth: 12)
                    .frame(width: w * 1.2, height: 70).offset(y: h * 0.38)
                Canvas { ctx, size in
                    var seed: UInt64 = 7
                    func rnd() -> CGFloat {
                        seed = seed &* 6364136223846793005 &+ 1442695040888963407
                        return CGFloat((seed >> 33) % 10_000) / 10_000
                    }
                    var pts: [CGPoint] = []
                    for _ in 0..<26 { pts.append(CGPoint(x: rnd() * size.width, y: rnd() * size.height)) }
                    var lines = Path()
                    for i in 0..<(pts.count - 1) where i % 3 != 2 {
                        lines.move(to: pts[i]); lines.addLine(to: pts[i + 1])
                    }
                    ctx.stroke(lines, with: .color(.white.opacity(0.16)), lineWidth: 0.8)
                    for p in pts {
                        let r = 1.2 + rnd() * 2
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.55)))
                    }
                }
                HeartShape().stroke(Color.white.opacity(0.10), lineWidth: 2).frame(width: w * 0.95, height: w * 0.7)
                    .rotationEffect(.degrees(-14)).offset(y: h * 0.12)
                RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(frameStyle, lineWidth: 2.5).padding(10)
                RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8).padding(18)
                ForEach(0..<4, id: \.self) { i in
                    SparkleShape().fill(Color.white.opacity(0.9)).frame(width: 13, height: 13)
                        .position(x: i % 2 == 0 ? 24 : w - 24, y: i < 2 ? 24 : h - 24)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private var frameStyle: AnyShapeStyle {
        switch style {
        case .gold: return AnyShapeStyle(LinearGradient(colors: Iridescent.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
        case .neon: return AnyShapeStyle(accent)
        case .holo: return AnyShapeStyle(AngularGradient(colors: Iridescent.rainbow, center: .center))
        default: return AnyShapeStyle(Color.white.opacity(0.7))
        }
    }
}
