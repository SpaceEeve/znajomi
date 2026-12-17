import SwiftUI
import Charts

struct StatItem: Identifiable {
    let id = UUID()
    let name: String
    let value: Double
    var color: Color = Color(hex: 0xFF6FA5)
}

struct DiscoverView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                VStack(spacing: 10) {
                    Picker("", selection: $tab) {
                        Text("📊 Statystyki").tag(0)
                        Text("🌌 Konstelacja").tag(1)
                    }
                    .pickerStyle(.segmented).padding(.horizontal)
                    if tab == 0 {
                        ScrollView { StatsContent().padding(.bottom, 30) }.scrollIndicators(.hidden)
                    } else {
                        ConstellationView().padding(.horizontal, 12).padding(.bottom, 12)
                    }
                }
            }
            .navigationTitle("Odkrywaj")
            .friendDestination()
            .globalActions()
        }
    }
}

// MARK: - Statystyki (Swift Charts)

struct StatsContent: View {
    @EnvironmentObject var store: Store

    private var friends: [Friend] { store.friends }

    private func counts(_ key: (Friend) -> String?) -> [StatItem] {
        var d: [String: Int] = [:]
        for f in friends { if let k = key(f) { d[k, default: 0] += 1 } }
        return d.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .enumerated().map { StatItem(name: $0.element.key, value: Double($0.element.value), color: Palette.accent($0.offset)) }
    }

    private var groupStats: [StatItem] { counts { $0.ext.group.isEmpty ? "Bez grupy" : $0.ext.group } }
    private var zodiacStats: [StatItem] { counts { $0.zodiac } }
    private var closenessStats: [StatItem] {
        (1...5).reversed().map { n in
            StatItem(name: String(repeating: "❤️", count: n), value: Double(friends.filter { $0.ext.closeness == n }.count), color: Palette.accent(5 - n))
        }
    }
    private var freshnessStats: [StatItem] {
        var b = [0, 0, 0, 0, 0]
        for f in friends {
            guard let d = f.daysSinceContact else { b[4] += 1; continue }
            if d < 7 { b[0] += 1 } else if d < 30 { b[1] += 1 } else if d < 90 { b[2] += 1 } else { b[3] += 1 }
        }
        let names = ["do 7 dni", "7–30 dni", "30–90 dni", "90+ dni", "brak danych"]
        let colors: [Color] = [.green, Color(hex: 0x8BD36B), .orange, .red, .gray]
        return (0..<5).map { StatItem(name: names[$0], value: Double(b[$0]), color: colors[$0]) }
    }
    private var longest: [StatItem] {
        let cal = Calendar.current
        return friends.compactMap { f -> StatItem? in
            guard let since = f.ext.knownSince else { return nil }
            let days = cal.dateComponents([.day], from: since, to: Date()).day ?? 0
            return StatItem(name: f.name, value: (Double(days) / 365.25 * 10).rounded() / 10, color: f.accentColor)
        }
        .sorted { $0.value > $1.value }.prefix(6).map { $0 }
    }
    private var neglected: [Friend] {
        Array(friends.filter { $0.needsContact }.sorted { ($0.daysSinceContact ?? 0) > ($1.daysSinceContact ?? 0) }.prefix(5))
    }

    var body: some View {
        if friends.isEmpty {
            VStack(spacing: 10) {
                EmptyStateIllustration(kind: .friends)
                Text("Dodaj znajomych, a pojawią się tu statystyki ✨").foregroundStyle(.secondary).multilineTextAlignment(.center)
            }.padding(.top, 50)
        } else {
            VStack(spacing: 14) {
                summary
                budget
                chartPanel("Znajomi wg grup", groupStats)
                chartPanel("Poziom bliskości", closenessStats)
                chartPanel("Świeżość kontaktów", freshnessStats)
                if !zodiacStats.isEmpty { chartPanel("Znaki zodiaku", zodiacStats) }
                if !longest.isEmpty { longestPanel }
                if !neglected.isEmpty { neglectedPanel }
            }
        }
    }

    private var summary: some View {
        let avg = Double(friends.map { $0.ext.closeness }.reduce(0, +)) / Double(max(friends.count, 1))
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            tile("💕", "\(friends.count)", "znajomych")
            tile("⭐", "\(friends.filter { $0.ext.favorite }.count)", "ulubionych")
            tile("❤️", String(format: "%.1f", avg), "średnia bliskość")
            tile("⏰", "\(friends.filter { $0.needsContact }.count)", "do odezwania się")
        }.padding(.horizontal)
    }

    private func tile(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(icon).font(.system(size: 22))
            Text(value).font(.rounded(26, .heavy))
            Text(label).font(.rounded(12, .medium)).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 12).panel()
    }

    private var budget: some View {
        let gifts = friends.flatMap { $0.ext.giftList }.filter { $0.status != .given }.compactMap { $0.price }.reduce(0, +)
        let loans = friends.flatMap { $0.ext.loans }.filter { !$0.returned }.compactMap { $0.amount }.reduce(0, +)
        return HStack(spacing: 10) {
            tile("🎁", money(gifts), "budżet na prezenty")
            tile("🤝", money(loans), "aktywne pożyczki")
        }.padding(.horizontal)
    }

    private func chartPanel(_ title: String, _ items: [StatItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: title)
            Chart(items) { it in
                BarMark(x: .value("Liczba", it.value), y: .value("Nazwa", it.name))
                    .foregroundStyle(it.color)
                    .cornerRadius(6)
                    .annotation(position: .trailing) { Text("\(Int(it.value))").font(.rounded(11, .bold)).foregroundStyle(.secondary) }
            }
            .chartXAxis(.hidden)
            .frame(height: CGFloat(items.count) * 30 + 12)
        }
        .padding(14).panel().padding(.horizontal)
    }

    private var longestPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Najdłuższe znajomości (lata)")
            Chart(longest) { it in
                BarMark(x: .value("Lata", it.value), y: .value("Osoba", it.name))
                    .foregroundStyle(it.color)
                    .cornerRadius(6)
                    .annotation(position: .trailing) { Text(String(format: "%.1f", it.value)).font(.rounded(11, .bold)).foregroundStyle(.secondary) }
            }
            .chartXAxis(.hidden)
            .frame(height: CGFloat(longest.count) * 30 + 12)
            Text("Ustaw „Znamy się od” w edycji profilu.").font(.rounded(11, .medium)).foregroundStyle(.secondary)
        }
        .padding(14).panel().padding(.horizontal)
    }

    private var neglectedPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "⏰ Zaniedbani — odezwij się!")
            ForEach(neglected) { f in
                NavigationLink(value: f.id) {
                    HStack(spacing: 10) {
                        Avatar(f: f, size: 38, status: true, animated: false)
                        Text(f.name).font(.rounded(15, .bold))
                        Spacer()
                        Text(f.daysSinceContact.map { "\($0) dni" } ?? "—").font(.rounded(13, .semibold)).foregroundStyle(.secondary)
                    }
                }.buttonStyle(.plain)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel().padding(.horizontal)
    }
}

// MARK: - Konstelacja znajomości

struct ConstellationView: View {
    @EnvironmentObject var store: Store
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private func radius(_ closeness: Int, _ maxR: CGFloat) -> CGFloat {
        maxR * (0.25 + CGFloat(5 - min(max(closeness, 1), 5)) * 0.18)
    }

    private func positions(center: CGPoint, maxR: CGFloat) -> [UUID: CGPoint] {
        var out: [UUID: CGPoint] = [:]
        for c in 1...5 {
            let ring = store.friends.filter { min(max($0.ext.closeness, 1), 5) == c }
                .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
            let r = radius(c, maxR)
            for (i, f) in ring.enumerated() {
                let a = 2 * Double.pi * Double(i) / Double(max(ring.count, 1)) + Double(c) * 0.9
                out[f.id] = CGPoint(x: center.x + r * CGFloat(cos(a)), y: center.y + r * CGFloat(sin(a)))
            }
        }
        return out
    }

    var body: some View {
        if store.friends.count < 2 {
            VStack(spacing: 10) {
                EmptyStateIllustration(kind: .friends)
                Text("Dodaj co najmniej dwie osoby, żeby zobaczyć konstelację 🌌").multilineTextAlignment(.center).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            sky
        }
    }

    private var sky: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let maxR = min(geo.size.width, geo.size.height) / 2 - 36
            let pos = positions(center: center, maxR: maxR)
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0B0820), Color(hex: 0x1D1245)], startPoint: .top, endPoint: .bottom)
                Canvas { ctx, size in
                    drawSky(&ctx, size: size, center: center, maxR: maxR, pos: pos)
                }
                ForEach(store.friends) { f in
                    if let p = pos[f.id] {
                        NavigationLink(value: f.id) { node(f) }.buttonStyle(.plain).position(p)
                    }
                }
                AppLogoView(size: 46, rounded: false).clipShape(Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 2))
                    .shadow(color: Color(hex: 0xFF6FA5, alpha: 0.8), radius: 12)
                    .position(center)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .scaleEffect(scale)
            .offset(offset)
            .gesture(drag.simultaneously(with: magnify))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Button {
                    Haptics.tap()
                    withAnimation(.spring()) { scale = 1; lastScale = 1; offset = .zero; lastOffset = .zero }
                } label: {
                    Image(systemName: "arrow.counterclockwise.circle.fill").font(.title2).foregroundStyle(.white.opacity(0.85)).padding(12)
                }
            }
            .overlay(alignment: .bottom) {
                Text("Im bliżej środka, tym bliższa osoba · szczypnij, aby przybliżyć")
                    .font(.rounded(10, .medium)).foregroundStyle(.white.opacity(0.6)).padding(.bottom, 8)
            }
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { v in offset = CGSize(width: lastOffset.width + v.translation.width, height: lastOffset.height + v.translation.height) }
            .onEnded { _ in lastOffset = offset }
    }

    private var magnify: some Gesture {
        MagnificationGesture()
            .onChanged { v in scale = min(max(lastScale * v, 0.6), 4) }
            .onEnded { _ in lastScale = scale }
    }

    private func node(_ f: Friend) -> some View {
        VStack(spacing: 1) {
            Avatar(f: f, size: CGFloat(24 + f.ext.closeness * 4), animated: false)
            Text(f.name).font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundColor(.white).lineLimit(1).frame(width: 64)
        }
    }

    private func drawSky(_ ctx: inout GraphicsContext, size: CGSize, center: CGPoint, maxR: CGFloat, pos: [UUID: CGPoint]) {
        // gwiezdny pył
        var seed: UInt64 = 42
        func rnd() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) % 10_000) / 10_000
        }
        for _ in 0..<70 {
            let p = CGPoint(x: rnd() * size.width, y: rnd() * size.height)
            let r = 0.5 + rnd() * 1.3
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.25 + Double(rnd()) * 0.4)))
        }
        // orbity
        for c in 1...5 {
            let r = radius(c, maxR)
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                       with: .color(.white.opacity(0.13)), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
        }
        // poświata centrum
        ctx.fill(Path(ellipseIn: CGRect(x: center.x - 70, y: center.y - 70, width: 140, height: 140)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFF6FA5, alpha: 0.5), .clear]), center: center, startRadius: 0, endRadius: 70))
        // promienie do środka
        for f in store.friends {
            guard let p = pos[f.id] else { continue }
            var line = Path()
            line.move(to: center)
            line.addLine(to: p)
            ctx.stroke(line, with: .color(f.accentColor.opacity(0.12)), lineWidth: 1)
        }
        // powiązania
        var seen = Set<String>()
        var edgeCount = 0
        for f in store.friends {
            for r in f.ext.relations {
                guard let a = pos[f.id], let b = pos[r.otherID], let other = store.friend(r.otherID) else { continue }
                let key = [f.id.uuidString, r.otherID.uuidString].sorted().joined()
                guard seen.insert(key).inserted else { continue }
                edgeCount += 1
                var line = Path()
                line.move(to: a)
                line.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 * 0.9 + center.x * 0.1, y: (a.y + b.y) / 2 * 0.9 + center.y * 0.1))
                ctx.stroke(line, with: .linearGradient(Gradient(colors: [f.accentColor, other.accentColor]), startPoint: a, endPoint: b), lineWidth: 5)
                ctx.opacity = 0.35
                ctx.stroke(line, with: .color(.white), lineWidth: 1.4)
                ctx.opacity = 1
                if !r.label.isEmpty && store.friends.count <= 30 {
                    let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                    ctx.draw(Text(r.label).font(.system(size: 8, weight: .medium, design: .rounded)).foregroundColor(.white.opacity(0.75)), at: mid)
                }
            }
        }
    }
}
