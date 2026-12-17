import SwiftUI

struct RouletteView: View {
    let onOpen: (UUID) -> Void
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var filter = "Wszyscy"
    @State private var current: Friend?
    @State private var spinning = false
    @State private var celebrate = false
    @State private var task: Task<Void, Never>?

    init(onOpen: @escaping (UUID) -> Void) { self.onOpen = onOpen }

    private var pool: [Friend] {
        switch filter {
        case "Wszyscy": return store.friends
        case "⏰ Zaległe": return store.friends.filter { $0.needsContact }
        default: return store.friends.filter { $0.ext.group == filter }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                VStack(spacing: 18) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["Wszyscy", "⏰ Zaległe"] + store.groups, id: \.self) { g in
                                Chip(title: g, selected: filter == g) { filter = g; current = nil }
                            }
                        }.padding(.horizontal)
                    }
                    Spacer(minLength: 0)
                    deck
                    Spacer(minLength: 0)
                    controls
                }
                .padding(.bottom, 20)
            }
            .confetti($celebrate)
            .navigationTitle("Do kogo napisać? 🎲")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { dismiss() } } }
            .onDisappear { task?.cancel() }
        }
        .presentationDetents([.large])
    }

    private var deck: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.ultraThinMaterial)
                .frame(width: 250, height: 330).rotationEffect(.degrees(-8)).offset(x: -12)
            RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.ultraThinMaterial)
                .frame(width: 250, height: 330).rotationEffect(.degrees(6)).offset(x: 10)
            Group {
                if let f = current {
                    VStack(spacing: 10) {
                        Avatar(f: f, size: 130, status: true, animated: !spinning)
                        Text(f.name).font(.rounded(28, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                        if !f.nick.isEmpty { Text("„\(f.nick)”").font(.rounded(14, .medium)).foregroundStyle(.secondary) }
                        if let d = f.daysSinceContact {
                            Text(Copy.lastContact(d)).font(.rounded(13, .semibold)).foregroundStyle(.secondary)
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        Text("🎲").font(.system(size: 70))
                        Text(pool.isEmpty ? "Brak osób w tym filtrze" : "Kto dziś?").font(.rounded(22, .heavy))
                    }
                }
            }
            .frame(width: 250, height: 330)
            .glassCard(accent: current?.accentColor ?? Color(hex: 0xFF6FA5), style: current?.ext.cardStyle ?? .classic,
                       vip: !spinning && ((current?.ext.closeness ?? 0) >= 5), radius: 30)
        }
        .scaleEffect(spinning ? 0.97 : 1)
        .animation(.spring(response: 0.3), value: spinning)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            Button { spin() } label: {
                Text(current == nil ? "Losuj!" : "Losuj ponownie").font(.rounded(18, .heavy)).frame(maxWidth: .infinity).padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent).disabled(pool.isEmpty || spinning)
            if let f = current, !spinning {
                HStack(spacing: 10) {
                    Button { dismiss(); onOpen(f.id) } label: { Text("Otwórz profil").frame(maxWidth: .infinity).padding(.vertical, 10) }
                        .buttonStyle(.bordered)
                    Button {
                        var g = f
                        g.logInteraction(.message)
                        store.upsert(g)
                        current = g
                        Haptics.success()
                    } label: { Text(Copy.talkedToday).frame(maxWidth: .infinity).padding(.vertical, 10) }
                        .buttonStyle(.bordered)
                }
                .font(.rounded(14, .bold))
            }
        }.padding(.horizontal, 24)
    }

    private func spin() {
        let list = pool
        guard !list.isEmpty, !spinning else { return }
        spinning = true
        celebrate = false
        task?.cancel()
        task = Task { @MainActor in
            let steps = Int.random(in: 16...24)
            for i in 0..<steps {
                if Task.isCancelled { spinning = false; return }
                current = list.randomElement()
                Haptics.select()
                try? await Task.sleep(nanoseconds: UInt64(45_000_000 + i * 15_000_000))
            }
            current = list.randomElement()
            spinning = false
            Haptics.success()
            celebrate = true
        }
    }
}
