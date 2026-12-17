import SwiftUI
import ContactsUI

// MARK: - Kolory opalizujące

enum Iridescent {
    static let colors: [Color] = [Color(hex: 0xFFD27D), Color(hex: 0xFF8FB1), Color(hex: 0xC39BFF), Color(hex: 0xFFF1C9), Color(hex: 0xFFD27D)]
    static let rainbow: [Color] = [Color(hex: 0xFF8FB1), Color(hex: 0xFFD27D), Color(hex: 0x8FF0C8), Color(hex: 0x8FC8FF), Color(hex: 0xC39BFF), Color(hex: 0xFF8FB1)]
}

func daysFromToday(_ d: Date) -> Int {
    let cal = Calendar.current
    return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day ?? 0
}

// MARK: - Tło aurora

struct AuroraBackground: View {
    @AppStorage("theme") private var themeRaw = AppTheme.roseQuartz.rawValue
    @Environment(\.colorScheme) private var system
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        let theme = AppTheme.from(themeRaw)
        let scheme = theme.resolved(system)
        let blobs = theme.blobs(system)
        let alpha: Double = scheme == .dark ? 0.50 : 0.60
        ZStack {
            LinearGradient(colors: theme.base(system), startPoint: .top, endPoint: .bottom)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    blob(blobs[0], alpha, w * 0.9).offset(x: drift ? -w * 0.25 : -w * 0.05, y: drift ? -h * 0.30 : -h * 0.18)
                    blob(blobs[1], alpha, w * 0.8).offset(x: drift ? w * 0.28 : w * 0.12, y: drift ? -h * 0.05 : -h * 0.15)
                    blob(blobs[2], alpha, w * 0.9).offset(x: drift ? -w * 0.10 : -w * 0.28, y: drift ? h * 0.28 : h * 0.38)
                    blob(blobs[3], alpha, w * 0.7).offset(x: drift ? w * 0.25 : w * 0.05, y: drift ? h * 0.40 : h * 0.22)
                }
                .frame(width: w, height: h)
                .blur(radius: 70)
                .animation(reduceMotion ? nil : .easeInOut(duration: 11).repeatForever(autoreverses: true), value: drift)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear { drift = true }
    }

    private func blob(_ c: Color, _ a: Double, _ d: CGFloat) -> some View {
        Circle().fill(c.opacity(a)).frame(width: d, height: d)
    }
}

// MARK: - Opalizująca ramka

struct IridescentBorder<S: InsettableShape>: View {
    let shape: S
    var width: CGFloat = 3
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if animated && !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                shape.strokeBorder(AngularGradient(colors: Iridescent.colors, center: .center,
                                                   angle: .degrees((t * 55).truncatingRemainder(dividingBy: 360))),
                                   lineWidth: width)
            }
        } else {
            shape.strokeBorder(AngularGradient(colors: Iridescent.colors, center: .center), lineWidth: width)
        }
    }
}

// MARK: - Avatar

struct Avatar: View {
    let f: Friend
    var size: CGFloat = 84
    var status = false          // pierścień statusu kontaktu
    var animated = true

    private var vip: Bool { f.ext.closeness >= 5 || f.ext.favorite }
    private var statusColor: Color? {
        switch f.contactStatus {
        case .fresh: return .green
        case .soon: return .orange
        case .overdue: return .red
        case .none: return nil
        }
    }
    private var uiImage: UIImage? {
        if let d = f.photo { return UIImage(data: d) }
        if f.ext.hasPhoto { return PhotoStore.image(f.id) }
        return nil
    }

    var body: some View {
        let ring = status && statusColor != nil
        let extra: CGFloat = ring ? 12 : 0
        ZStack {
            if ring, let c = statusColor {
                Circle().stroke(c, lineWidth: max(3, size * 0.04)).frame(width: size + 12, height: size + 12)
            }
            ZStack {
                Circle().fill(f.accentColor.opacity(0.22))
                if let ui = uiImage {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    Text(f.emoji).font(.system(size: size * 0.46))
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                if vip {
                    IridescentBorder(shape: Circle(), width: max(3, size * 0.045), animated: animated)
                } else {
                    Circle().strokeBorder(f.accentColor.opacity(0.55), lineWidth: max(2.5, size * 0.035))
                }
            }
        }
        .frame(width: size + extra, height: size + extra)
    }
}

// MARK: - Szklane karty

struct GlassCard: ViewModifier {
    var accent: Color
    var style: CardStyle = .classic
    var vip = false
    var radius: CGFloat = 22
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background { ZStack { shape.fill(.ultraThinMaterial); tintLayer(shape) } }
            .overlay { border(shape) }
            .shadow(color: accent.opacity(style == .neon ? 0.55 : 0.22), radius: style == .neon ? 14 : 9, y: 5)
    }

    @ViewBuilder private func tintLayer(_ shape: RoundedRectangle) -> some View {
        switch style {
        case .classic: shape.fill(Color.white.opacity(scheme == .dark ? 0.03 : 0.12))
        case .neon: shape.fill(accent.opacity(0.10))
        case .gold: shape.fill(LinearGradient(colors: [Color(hex: 0xFFD27D, alpha: 0.22), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .pastel: shape.fill(accent.opacity(0.18))
        case .holo: shape.fill(LinearGradient(colors: [Color(hex: 0xFF8FB1, alpha: 0.14), Color(hex: 0x8FC8FF, alpha: 0.14), Color(hex: 0xFFE9A0, alpha: 0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }

    @ViewBuilder private func border(_ shape: RoundedRectangle) -> some View {
        if vip {
            IridescentBorder(shape: shape, width: 2.5)
        } else {
            switch style {
            case .classic: shape.strokeBorder(Color.white.opacity(scheme == .dark ? 0.15 : 0.6), lineWidth: 1)
            case .neon: shape.strokeBorder(accent, lineWidth: 1.8)
            case .gold: shape.strokeBorder(LinearGradient(colors: Iridescent.colors, startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.8)
            case .pastel: shape.strokeBorder(accent.opacity(0.4), lineWidth: 1.2)
            case .holo: shape.strokeBorder(AngularGradient(colors: Iridescent.rainbow, center: .center), lineWidth: 1.8)
            }
        }
    }
}

struct Panel: ViewModifier {
    var radius: CGFloat = 18
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(.ultraThinMaterial))
            .overlay(shape.strokeBorder(Color.white.opacity(scheme == .dark ? 0.12 : 0.5), lineWidth: 1))
    }
}

extension View {
    func glassCard(accent: Color, style: CardStyle = .classic, vip: Bool = false, radius: CGFloat = 22) -> some View {
        modifier(GlassCard(accent: accent, style: style, vip: vip, radius: radius))
    }
    func panel(radius: CGFloat = 18) -> some View { modifier(Panel(radius: radius)) }
    func friendDestination() -> some View {
        navigationDestination(for: UUID.self) { DetailView(id: $0) }
    }
    func globalActions() -> some View { modifier(GlobalActions()) }
    func confetti(_ active: Binding<Bool>) -> some View { modifier(ConfettiModifier(active: active)) }
}

// MARK: - Globalne akcje (ustawienia + szybkie dodawanie)

struct GlobalActions: ViewModifier {
    @State private var showSettings = false
    @State private var editing: Friend?

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { Haptics.tap(); showSettings = true } label: { Image(systemName: "gearshape.fill") }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { Haptics.tap(); editing = Friend.fresh() } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                }
            }
            .sheet(item: $editing) { EditFriendView(friend: $0) }
            .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

extension Friend {
    /// Nowa osoba z losowym kolorem akcentu.
    static func fresh() -> Friend {
        var f = Friend()
        var e = f.ext
        e.accent = Int.random(in: 0..<Palette.accents.count)
        f.ext = e
        return f
    }
}

// MARK: - Konfetti

struct ConfettiView: View {
    private struct Piece {
        let x: Double, delay: Double, speed: Double, size: Double, rot: Double, drift: Double, spin: Double
        let color: Color, round: Bool
    }
    @State private var start = Date()
    private let pieces: [Piece]

    init(count: Int = 110) {
        let colors: [Color] = [Color(hex: 0xFF6FA5), Color(hex: 0xFFD27D), Color(hex: 0xA678F0), Color(hex: 0x3DDBB0), Color(hex: 0x4F9DFF), .white]
        pieces = (0..<count).map { _ in
            Piece(x: Double.random(in: 0...1), delay: Double.random(in: 0...0.9), speed: Double.random(in: 0.55...1.1),
                  size: Double.random(in: 6...11), rot: Double.random(in: 0...6.28), drift: Double.random(in: 10...40),
                  spin: Double.random(in: 120...480), color: colors.randomElement() ?? .pink, round: Bool.random())
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSince(start)
                for p in pieces {
                    let tt = t - p.delay
                    guard tt > 0 else { continue }
                    let y = -20 + tt * p.speed * size.height * 0.5
                    guard y < size.height + 20 else { continue }
                    let x = p.x * size.width + sin(tt * 3 + p.rot) * p.drift
                    var layer = ctx
                    layer.translateBy(x: x, y: y)
                    layer.rotate(by: .degrees(p.spin * tt))
                    let rect = CGRect(x: -p.size / 2, y: -p.size / 3, width: p.size, height: p.size * 0.66)
                    layer.opacity = max(0, 1 - tt / 3.2)
                    layer.fill(p.round ? Path(ellipseIn: rect) : Path(rect), with: .color(p.color))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

struct ConfettiModifier: ViewModifier {
    @Binding var active: Bool
    @AppStorage("confetti") private var enabled = true

    func body(content: Content) -> some View {
        content
            .overlay {
                if active && enabled {
                    ConfettiView()
                        .transition(.opacity)
                        .task {
                            try? await Task.sleep(nanoseconds: 3_400_000_000)
                            withAnimation { active = false }
                        }
                }
            }
            .onChange(of: active) { v in if v && !enabled { active = false } }
    }
}

// MARK: - Karta 3D (flip)

struct FlipView<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        ZStack {
            front.opacity(angle < 90 ? 1 : 0)
            back.rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0)).opacity(angle >= 90 ? 1 : 0)
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
    }
}

// MARK: - Drobne elementy UI

struct Chip: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button { Haptics.select(); action() } label: {
            Text(title).font(.rounded(14, .bold)).padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(selected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.ultraThinMaterial)))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0 : 0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String
    var body: some View {
        if !value.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(icon) \(label)").font(.rounded(12, .bold)).foregroundStyle(.secondary)
                Text(value).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.rounded(15, .heavy)).frame(maxWidth: .infinity, alignment: .leading)
    }
}

func money(_ v: Double) -> String {
    let s = v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.2f", v)
    return "\(s) zł"
}

// MARK: - Linki kontaktowe

enum ContactLinks {
    static func digits(_ s: String) -> String { s.filter { "+0123456789".contains($0) } }

    static func phone(_ f: Friend) -> URL? {
        let d = digits(f.phone)
        return d.isEmpty ? nil : URL(string: "tel:\(d)")
    }
    static func sms(_ f: Friend) -> URL? {
        let d = digits(f.phone)
        return d.isEmpty ? nil : URL(string: "sms:\(d)")
    }
    static func whatsapp(_ f: Friend) -> URL? {
        let raw = f.ext.whatsapp.isEmpty ? f.phone : f.ext.whatsapp
        var d = raw.filter { "0123456789".contains($0) }
        if d.hasPrefix("00") { d.removeFirst(2) }
        if d.count == 9 { d = "48" + d }          // domyślnie numer polski
        return d.isEmpty ? nil : URL(string: "https://wa.me/\(d)")
    }
    static func handle(_ s: String) -> String {
        s.replacingOccurrences(of: "@", with: "").trimmingCharacters(in: .whitespaces)
    }
    static func instagram(_ f: Friend) -> URL? {
        let h = handle(f.insta)
        return h.isEmpty ? nil : URL(string: "https://instagram.com/\(h)")
    }
    static func tiktok(_ f: Friend) -> URL? {
        let h = handle(f.ext.tiktok)
        return h.isEmpty ? nil : URL(string: "https://www.tiktok.com/@\(h)")
    }
    static func mail(_ f: Friend) -> URL? {
        let m = f.ext.email.trimmingCharacters(in: .whitespaces)
        return m.isEmpty ? nil : URL(string: "mailto:\(m)")
    }
}

// MARK: - Wybór z kontaktów (przez UIKit, żeby uniknąć podwójnego zamykania okna)

final class ContactPresenter: NSObject, CNContactPickerDelegate {
    static let shared = ContactPresenter()
    private var onPick: ((CNContact) -> Void)?

    func present(_ onPick: @escaping (CNContact) -> Void) {
        self.onPick = onPick
        let p = CNContactPickerViewController()
        p.delegate = self
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              var top = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        while let next = top.presentedViewController { top = next }
        top.present(p, animated: true)
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        let cb = onPick
        onPick = nil
        DispatchQueue.main.async { cb?(contact) }
    }
}

// MARK: - Karta „Paszport przyjaźni” (eksport do PNG)

struct PassportCard: View {
    let f: Friend
    let style: CardStyle

    private var gradient: [Color] {
        let a = f.accentColor
        switch style {
        case .classic: return [a.opacity(0.95), Color(hex: 0x6C4BD1)]
        case .neon: return [Color(hex: 0x0B0820), Color(hex: 0x1D0F3F)]
        case .gold: return [Color(hex: 0x3B2A66), Color(hex: 0xB0508A)]
        case .pastel: return [Color(hex: 0xFFE3EE), Color(hex: 0xE8DEFF)]
        case .holo: return [Color(hex: 0x8FC8FF), Color(hex: 0xFF8FB1), Color(hex: 0xC39BFF)]
        }
    }
    private var textColor: Color { style == .pastel ? Color(hex: 0x4A3340) : .white }

    var body: some View {
        ZStack {
            LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
            PassportDecor(accent: f.accentColor, style: style)
            VStack(spacing: 10) {
                Text("PASZPORT PRZYJAŹNI").font(.rounded(12, .heavy)).tracking(3).opacity(0.85)
                Avatar(f: f, size: 128, animated: false).padding(.top, 4)
                Text(f.name).font(.rounded(32, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                if !f.nick.isEmpty { Text("„\(f.nick)”").font(.rounded(15, .medium)).opacity(0.85) }
                HStack(spacing: 8) {
                    if !f.ext.group.isEmpty { tag("🏷️ \(f.ext.group)") }
                    if let z = f.zodiac { tag(z) }
                }
                VStack(spacing: 6) {
                    if f.hasBday { line("🎂", f.ext.bdayHasYear ? f.bday.formatted(date: .long, time: .omitted) : f.bday.formatted(.dateTime.day().month(.wide))) }
                    line("💗", String(repeating: "❤️", count: f.ext.closeness))
                    if !f.drink.isEmpty { line("🧋", f.drink) }
                    if !f.food.isEmpty { line("🍕", f.food) }
                    if !f.color.isEmpty { line("🎨", f.color) }
                }.padding(.top, 4)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    AppLogoView(size: 22)
                    Text("Super znajomi").font(.rounded(12, .bold)).opacity(0.85)
                }
            }
            .foregroundStyle(textColor)
            .padding(.horizontal, 30).padding(.vertical, 34)
        }
        .frame(width: 340, height: 540)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private func tag(_ s: String) -> some View {
        Text(s).font(.rounded(13, .bold)).padding(.horizontal, 11).padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(style == .pastel ? 0.6 : 0.2)))
    }
    private func line(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 8) { Text(icon); Text(text).lineLimit(1) }
            .font(.rounded(15, .semibold))
            .padding(.horizontal, 14).padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(Color.white.opacity(style == .pastel ? 0.55 : 0.14)))
    }
}

enum PassportExporter {
    @MainActor
    static func png(for f: Friend, style: CardStyle) -> URL? {
        let renderer = ImageRenderer(content: PassportCard(f: f, style: style))
        renderer.scale = 3
        guard let ui = renderer.uiImage, let data = ui.pngData() else { return nil }
        let safe = f.name.filter { $0.isLetter || $0.isNumber }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("paszport-\(safe.isEmpty ? "znajomy" : safe).png")
        do { try data.write(to: url, options: .atomic); return url } catch { return nil }
    }
}
