import SwiftUI

enum SortMode: String, CaseIterable {
    case name = "Imię A–Z"
    case bday = "Najbliższe urodziny"
    case contact = "Dawno nie gadałam"
    case close = "Najbliżsi"
    case recent = "Ostatnio edytowani"
}

enum ViewMode: String, CaseIterable {
    case grid, list, compact
    var title: String {
        switch self {
        case .grid: return "Kafelki"
        case .list: return "Lista"
        case .compact: return "Małe avatary"
        }
    }
    var icon: String {
        switch self {
        case .grid: return "square.grid.2x2"
        case .list: return "list.bullet"
        case .compact: return "circle.grid.3x3"
        }
    }
}

struct FriendsListView: View {
    @EnvironmentObject var store: Store
    @AppStorage("tone") private var tone = "warm"
    @Environment(\.openURL) private var openURL
    @AppStorage("sort") private var sortRaw = SortMode.name.rawValue
    @AppStorage("layout") private var layoutRaw = ViewMode.grid.rawValue
    @State private var query = ""
    @State private var filter = FriendsListView.all
    @State private var path = NavigationPath()
    @State private var showRoulette = false
    @State private var celebrate = false

    static let all = "Wszyscy"
    static let fav = "⭐ Ulubieni"
    static let due = "⏰ Do odezwania się"

    private var layout: ViewMode { ViewMode(rawValue: layoutRaw) ?? .grid }

    // MARK: dane

    private var filtered: [Friend] {
        var s = store.friends
        switch filter {
        case FriendsListView.all: break
        case FriendsListView.fav: s = s.filter { $0.ext.favorite }
        case FriendsListView.due: s = s.filter { $0.needsContact }
        default: s = s.filter { $0.ext.group == filter }
        }
        let q = Friend.fold(query.trimmingCharacters(in: .whitespaces))
        if !q.isEmpty { s = s.filter { $0.searchIndex.contains(q) } }
        switch SortMode(rawValue: sortRaw) ?? .name {
        case .name: s.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .bday: s.sort { ($0.daysToBirthday ?? 999) < ($1.daysToBirthday ?? 999) }
        case .contact: s.sort { ($0.ext.lastContact ?? .distantPast) < ($1.ext.lastContact ?? .distantPast) }
        case .close: s.sort { $0.ext.closeness > $1.ext.closeness }
        case .recent: s.sort { ($0.updatedAt ?? .distantPast) > ($1.updatedAt ?? .distantPast) }
        }
        return s.filter { $0.ext.favorite } + s.filter { !$0.ext.favorite }
    }

    private var upcoming: [FriendEvent] {
        var all: [FriendEvent] = []
        for friend in store.friends {
            let events = friend.events(horizonDays: 30)
            for event in events {
                if event.kind == .birthday || event.kind == .special {
                    all.append(event)
                }
            }
        }
        all.sort { $0.date < $1.date }
        return Array(all.prefix(12))
    }

    private var birthdayToday: [Friend] { store.friends.filter { $0.daysToBirthday == 0 } }

    // MARK: widok

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                AuroraBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        header
                        if !upcoming.isEmpty { upcomingStrip }
                        if !store.friends.isEmpty { chips }
                        content
                    }
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .confetti($celebrate)
            .navigationTitle("Super znajomi")
            .searchable(text: $query, prompt: Copy.searchPrompt)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { Haptics.medium(); showRoulette = true } label: { Image(systemName: "dice.fill") }
                        .disabled(store.friends.isEmpty)
                    Menu {
                        Picker("Widok", selection: $layoutRaw) {
                            ForEach(ViewMode.allCases, id: \.rawValue) { Label($0.title, systemImage: $0.icon).tag($0.rawValue) }
                        }
                        Picker("Sortuj", selection: $sortRaw) {
                            ForEach(SortMode.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
                        }
                    } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
                }
            }
            .friendDestination()
            .globalActions()
            .sheet(isPresented: $showRoulette) { RouletteView { id in path.append(id) } }
            .onAppear {
                if !birthdayToday.isEmpty { celebrate = true }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text(Copy.subtitle(store.friends.count))
                .font(.rounded(14, .semibold)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal)
            if !birthdayToday.isEmpty {
                Text("🎉 Dziś urodziny: " + birthdayToday.map { $0.name }.joined(separator: ", "))
                    .font(.rounded(15, .bold)).padding(12).frame(maxWidth: .infinity)
                    .glassCard(accent: Color(hex: 0xFFD27D), style: .gold, vip: true, radius: 18)
                    .padding(.horizontal)
            }
        }
    }

    private var upcomingStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🎂 Nadchodzące").font(.rounded(17, .heavy)).padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(upcoming) { e in
                        if let f = store.friend(e.friendID) {
                            NavigationLink(value: f.id) { upcomingCard(f, e) }.buttonStyle(.plain)
                        }
                    }
                }.padding(.horizontal)
            }
        }
    }

    private func upcomingCard(_ f: Friend, _ e: FriendEvent) -> some View {
        let d = daysFromToday(e.date)
        return VStack(spacing: 4) {
            Avatar(f: f, size: 58)
            Text(f.name).font(.rounded(13, .bold)).lineLimit(1)
            Text(e.kind.emoji + " " + (d == 0 ? "dziś!" : "za \(d) dni"))
                .font(.rounded(11, .heavy)).foregroundStyle(f.accentColor)
        }
        .frame(width: 92).padding(.vertical, 10)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, radius: 18)
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach([FriendsListView.all, FriendsListView.fav, FriendsListView.due] + store.groups, id: \.self) { g in
                    Chip(title: g, selected: filter == g) { withAnimation(.spring(response: 0.3)) { filter = g } }
                }
            }.padding(.horizontal)
        }
    }

    @ViewBuilder private var content: some View {
        if store.friends.isEmpty {
            VStack(spacing: 10) {
                EmptyStateIllustration(kind: .friends)
                Text(Copy.emptyList).multilineTextAlignment(.center).foregroundStyle(.secondary).font(.rounded(16, .medium))
            }.padding(.top, 40)
        } else if filtered.isEmpty {
            VStack(spacing: 10) {
                EmptyStateIllustration(kind: .search)
                Text("Nic nie znaleziono").foregroundStyle(.secondary).font(.rounded(16, .medium))
            }.padding(.top, 30)
        } else {
            switch layout {
            case .grid:
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(filtered) { f in
                        NavigationLink(value: f.id) { FriendCard(f: f) }.buttonStyle(.plain).contextMenu { menu(f) }
                    }
                }.padding(.horizontal)
            case .list:
                LazyVStack(spacing: 10) {
                    ForEach(filtered) { f in
                        NavigationLink(value: f.id) { FriendRow(f: f) }.buttonStyle(.plain).contextMenu { menu(f) }
                    }
                }.padding(.horizontal)
            case .compact:
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], spacing: 14) {
                    ForEach(filtered) { f in
                        NavigationLink(value: f.id) {
                            VStack(spacing: 4) {
                                Avatar(f: f, size: 64)
                                Text(f.name).font(.rounded(12, .bold)).lineLimit(1)
                            }
                        }.buttonStyle(.plain).contextMenu { menu(f) }
                    }
                }.padding(.horizontal)
            }
        }
    }

    // MARK: menu kontekstowe

    @ViewBuilder private func menu(_ f: Friend) -> some View {
        Button { path.append(f.id) } label: { Label("Otwórz profil", systemImage: "person.crop.circle") }
        if let u = ContactLinks.phone(f) { Button { openURL(u) } label: { Label("Zadzwoń", systemImage: "phone.fill") } }
        if let u = ContactLinks.sms(f) { Button { openURL(u) } label: { Label("SMS", systemImage: "message.fill") } }
        if let u = ContactLinks.whatsapp(f) { Button { openURL(u) } label: { Label("WhatsApp", systemImage: "bubble.left.and.bubble.right.fill") } }
        if let u = ContactLinks.instagram(f) { Button { openURL(u) } label: { Label("Instagram", systemImage: "camera.fill") } }
        Button {
            var g = f
            g.logInteraction(.message)
            store.upsert(g)
            Haptics.success()
        } label: { Label(Copy.warm ? "Odezwałam się dziś" : "Kontakt dziś", systemImage: "checkmark.circle.fill") }
        Button {
            var g = f
            var e = g.ext
            e.favorite.toggle()
            g.ext = e
            store.upsert(g)
            Haptics.medium()
        } label: { Label(f.ext.favorite ? "Usuń z ulubionych" : "Dodaj do ulubionych", systemImage: f.ext.favorite ? "star.slash" : "star") }
    }
}

// MARK: - Karta w siatce

struct FriendCard: View {
    let f: Friend
    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                Avatar(f: f, size: 84)
                if f.ext.favorite { Text("⭐").font(.system(size: 18)).offset(x: 8, y: -4) }
            }
            Text(f.name).font(.rounded(17, .bold)).multilineTextAlignment(.center).lineLimit(2)
            if !f.nick.isEmpty { Text(f.nick).font(.rounded(12, .medium)).foregroundStyle(.secondary).lineLimit(1) }
            Text(String(repeating: "❤️", count: f.ext.closeness)).font(.system(size: 9))
            if let d = f.daysToBirthday, d <= 30 {
                Text(d == 0 ? "🎉 dziś urodziny!" : "🎂 za \(d) dni").font(.rounded(12, .heavy))
                    .padding(.horizontal, 10).padding(.vertical, 3).background(f.accentColor.opacity(0.2), in: Capsule())
            }
            if f.needsContact, let d = f.daysSinceContact {
                Text("💬 \(d) dni temu").font(.rounded(11, .semibold)).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16).padding(.horizontal, 8)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, vip: f.ext.closeness >= 5 || f.ext.favorite)
    }
}

// MARK: - Wiersz listy

struct FriendRow: View {
    let f: Friend
    var body: some View {
        HStack(spacing: 12) {
            Avatar(f: f, size: 54)
            VStack(alignment: .leading, spacing: 2) {
                Text(f.name).font(.rounded(17, .bold))
                Text([f.nick, f.ext.group].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.rounded(12, .medium)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if let d = f.daysToBirthday, d <= 30 {
                    Text(d == 0 ? "🎉 dziś" : "🎂 \(d) dni").font(.rounded(12, .heavy)).foregroundStyle(f.accentColor)
                }
                if f.needsContact, let d = f.daysSinceContact {
                    Text("💬 \(d) dni").font(.rounded(11, .semibold)).foregroundStyle(.secondary)
                }
                Text(String(repeating: "❤️", count: f.ext.closeness)).font(.system(size: 9))
            }
            if f.ext.favorite { Text("⭐") }
        }
        .padding(12)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, vip: f.ext.closeness >= 5 || f.ext.favorite, radius: 20)
    }
}
