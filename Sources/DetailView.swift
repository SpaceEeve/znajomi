import SwiftUI

enum QuickAdd: String, Identifiable {
    case contact, memory, gift, loan, date
    var id: String { rawValue }
    var title: String {
        switch self {
        case .contact: return "＋ Kontakt"
        case .memory: return "＋ Wspomnienie"
        case .gift: return "＋ Prezent"
        case .loan: return "＋ Pożyczka"
        case .date: return "＋ Ważna data"
        }
    }
}

struct DetailView: View {
    let id: UUID
    @EnvironmentObject var store: Store
    @AppStorage("tone") private var tone = "warm"
    @Environment(\.openURL) private var openURL
    @State private var editing: Friend?
    @State private var quick: QuickAdd?
    @State private var flipped = false
    @State private var celebrate = false
    @State private var showPassport = false

    var body: some View {
        ZStack {
            AuroraBackground()
            if let f = store.friend(id) {
                content(f)
            } else {
                VStack(spacing: 8) {
                    EmptyStateIllustration(kind: .friends)
                    Text("Ta osoba została usunięta").foregroundStyle(.secondary)
                }
            }
        }
        .confetti($celebrate)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    if var g = store.friend(id) {
                        var e = g.ext
                        e.favorite.toggle()
                        g.ext = e
                        store.upsert(g)
                        Haptics.medium()
                    }
                } label: { Image(systemName: (store.friend(id)?.ext.favorite ?? false) ? "star.fill" : "star") }
                Button("Edytuj") { editing = store.friend(id) }
            }
        }
        .sheet(item: $editing) { EditFriendView(friend: $0) }
        .sheet(item: $quick) { QuickAddSheet(kind: $0, friendID: id) }
        .sheet(isPresented: $showPassport) { PassportSheet(friendID: id) }
        .onAppear {
            if store.friend(id)?.daysToBirthday == 0 { celebrate = true }
        }
    }

    // MARK: zawartość

    private func content(_ f: Friend) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                header(f)
                VStack(spacing: 14) {
                    Group {
                    if !f.allergy.isEmpty {
                        Text("🚨 Alergie / czego nie je: \(f.allergy)")
                            .font(.rounded(14, .bold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Color.red.gradient))
                            .frame(maxWidth: .infinity)
                    }
                    flipCard(f)
                    actions(f)
                    contactBlock(f)
                    quickAddBar
                    infoPanel(f)
                    }
                    Group {
                    if !f.ext.giftList.isEmpty { giftsPanel(f) }
                    if !f.ext.loans.isEmpty { loansPanel(f) }
                    if !f.ext.specialDates.isEmpty { datesPanel(f) }
                    if !f.ext.relations.isEmpty { relationsPanel(f) }
                    if !f.ext.memories.isEmpty { memoriesPanel(f) }
                    if !f.ext.interactions.isEmpty { historyPanel(f) }
                    }
                    Button { Haptics.tap(); showPassport = true } label: {
                        Label("Paszport przyjaźni (udostępnij kartę)", systemImage: "square.and.arrow.up")
                            .font(.rounded(15, .bold)).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent).tint(f.accentColor)
                }
                .padding(.horizontal).padding(.top, 8).padding(.bottom, 40)
            }
        }
        .coordinateSpace(name: "scroll")
        .scrollIndicators(.hidden)
    }

    /// Rozciągany nagłówek (parallax) z poświatą wokół avatara.
    private func header(_ f: Friend) -> some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .named("scroll")).minY
            let stretch = max(0, minY)
            ZStack {
                LinearGradient(colors: [f.accentColor.opacity(0.55), f.accentColor.opacity(0.0)], startPoint: .top, endPoint: .bottom)
                Circle().fill(RadialGradient(colors: [f.accentColor.opacity(0.65), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240).offset(y: 6)
                VStack(spacing: 6) {
                    Avatar(f: f, size: 118, status: true)
                        .scaleEffect(1 + stretch / 700)
                    Text(f.name).font(.rounded(28, .heavy))
                    HStack(spacing: 6) {
                        if !f.ext.group.isEmpty { Text("🏷️ \(f.ext.group)") }
                        Text(String(repeating: "❤️", count: f.ext.closeness)).font(.system(size: 11))
                    }.font(.rounded(13, .semibold)).foregroundStyle(.secondary)
                }.padding(.top, 20)
            }
            .frame(width: geo.size.width, height: 270 + stretch)
            .offset(y: minY > 0 ? -minY : -minY * 0.4)
        }
        .frame(height: 270)
    }

    private func flipCard(_ f: Friend) -> some View {
        let vip = f.ext.closeness >= 5 || f.ext.favorite
        return VStack(spacing: 6) {
            FlipView(angle: flipped ? 180 : 0, front: front(f, vip), back: back(f, vip))
                .onTapGesture {
                    Haptics.medium()
                    withAnimation(.spring(response: 0.7, dampingFraction: 0.78)) { flipped.toggle() }
                }
            Text(flipped ? "dotknij, aby wrócić" : "dotknij kartę, aby zobaczyć ściągę ✨")
                .font(.rounded(11, .medium)).foregroundStyle(.secondary)
        }
    }

    private func front(_ f: Friend, _ vip: Bool) -> some View {
        VStack(spacing: 8) {
            Avatar(f: f, size: 96)
            Text(f.name).font(.rounded(24, .heavy))
            if !f.nick.isEmpty { Text("„\(f.nick)”").font(.rounded(14, .medium)).foregroundStyle(.secondary) }
            HStack(spacing: 8) {
                if let z = f.zodiac { pill(z, f.accentColor) }
                if let a = f.age { pill("\(a) lat", f.accentColor) }
            }
            if let d = f.daysToBirthday {
                pill(d == 0 ? "🎉 dziś urodziny!" : "🎂 za \(d) dni", f.accentColor)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 250)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, vip: vip, radius: 26)
    }

    private func back(_ f: Friend, _ vip: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ściąga ✨").font(.rounded(18, .heavy))
            row("🧋", "Napój", f.drink)
            row("🍕", "Jedzenie", f.food)
            row("🚨", "Alergie", f.allergy)
            row("👕", "Rozmiary", f.ext.sizes)
            row("🎨", "Kolor", f.color)
            if let d = f.daysSinceContact { row("💬", "Ostatni kontakt", Copy.lastContact(d)) }
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 250, alignment: .topLeading)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, vip: vip, radius: 26)
    }

    private func row(_ icon: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text("\(icon) \(label)").font(.rounded(13, .bold)).foregroundStyle(.secondary)
            Spacer()
            Text(value.isEmpty ? "—" : value).font(.rounded(14, .semibold)).multilineTextAlignment(.trailing)
        }
    }

    private func pill(_ s: String, _ c: Color) -> some View {
        Text(s).font(.rounded(13, .bold)).padding(.horizontal, 11).padding(.vertical, 5)
            .background(c.opacity(0.2), in: Capsule())
    }

    // MARK: akcje i kontakt

    private func actions(_ f: Friend) -> some View {
        let items: [(String, URL?)] = [
            ("📞 Zadzwoń", ContactLinks.phone(f)), ("💬 SMS", ContactLinks.sms(f)),
            ("🟢 WhatsApp", ContactLinks.whatsapp(f)), ("📸 Instagram", ContactLinks.instagram(f)),
            ("🎵 TikTok", ContactLinks.tiktok(f)), ("✉️ E-mail", ContactLinks.mail(f))
        ]
        let available = items.compactMap { item -> (String, URL)? in
            if let u = item.1 { return (item.0, u) }
            return nil
        }
        return Group {
            if !available.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(available, id: \.0) { a in
                            Link(destination: a.1) {
                                Text(a.0).font(.rounded(14, .bold)).padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(f.accentColor.opacity(0.22), in: Capsule())
                            }
                        }
                    }
                }
            }
        }
    }

    private func contactBlock(_ f: Friend) -> some View {
        VStack(spacing: 8) {
            Button {
                var g = f
                g.logInteraction(.message)
                store.upsert(g)
                Haptics.success()
            } label: {
                Text(Copy.talkedToday).font(.rounded(16, .bold)).frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent).tint(f.accentColor)
            VStack(spacing: 2) {
                if let d = f.daysSinceContact { Text(Copy.lastContact(d)) }
                if let n = f.ext.contactIntervalDays { Text("Przypomnienie co \(n) dni").foregroundStyle(statusColor(f)) }
            }.font(.rounded(12, .medium)).foregroundStyle(.secondary)
        }
    }

    private func statusColor(_ f: Friend) -> Color {
        switch f.contactStatus {
        case .fresh: return .green
        case .soon: return .orange
        case .overdue: return .red
        case .none: return .secondary
        }
    }

    private var quickAddBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach([QuickAdd.contact, .memory, .gift, .loan, .date]) { q in
                    Button { Haptics.tap(); quick = q } label: {
                        Text(q.title).font(.rounded(13, .bold)).padding(.horizontal, 12).padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: panele informacji

    private func infoPanel(_ f: Friend) -> some View {
        let b: String = f.hasBday ? (f.ext.bdayHasYear ? f.bday.formatted(date: .long, time: .omitted) : f.bday.formatted(.dateTime.day().month(.wide))) : ""
        return VStack(alignment: .leading, spacing: 10) {
            Group {
            InfoRow(icon: "🎂", label: "Urodziny", value: b)
            InfoRow(icon: "🔮", label: "Znak zodiaku", value: f.zodiac ?? "")
            InfoRow(icon: "🏷️", label: "Ksywka", value: f.nick)
            InfoRow(icon: "📱", label: "Telefon", value: f.phone)
            InfoRow(icon: "✉️", label: "E-mail", value: f.ext.email)
            InfoRow(icon: "📸", label: "Instagram", value: f.insta)
            InfoRow(icon: "🟢", label: "WhatsApp", value: f.ext.whatsapp)
            InfoRow(icon: "🎵", label: "TikTok", value: f.ext.tiktok)
            InfoRow(icon: "🎮", label: "Discord", value: f.ext.discord)
            }
            Group {
            InfoRow(icon: "💫", label: "Jak się poznaliśmy", value: f.met)
            InfoRow(icon: "📅", label: "Znamy się od", value: knownText(f))
            InfoRow(icon: "🎨", label: "Ulubiony kolor", value: f.color)
            InfoRow(icon: "🍕", label: "Ulubione jedzenie", value: f.food)
            InfoRow(icon: "🧋", label: "Ulubiony napój", value: f.drink)
            InfoRow(icon: "👕", label: "Rozmiary", value: f.ext.sizes)
            InfoRow(icon: "📝", label: "Notatki", value: f.notes)
            ForEach(f.custom) { InfoRow(icon: "✨", label: $0.key, value: $0.value) }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func knownText(_ f: Friend) -> String {
        guard let s = f.ext.knownSince else { return "" }
        let y = Calendar.current.dateComponents([.year], from: s, to: Date()).year ?? 0
        let when = s.formatted(date: .long, time: .omitted)
        return y > 0 ? "\(when) (\(y) \(Copy.plural(y, "rok", "lata", "lat")))" : when
    }

    private func giftsPanel(_ f: Friend) -> some View {
        let total = f.ext.giftList.filter { $0.status != .given }.compactMap { $0.price }.reduce(0, +)
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "🎁 Lista prezentów")
            ForEach(f.ext.giftList) { g in
                HStack(alignment: .top, spacing: 10) {
                    Button { cycle(f, g) } label: { Text(g.status.emoji).font(.system(size: 22)) }.buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(g.text).strikethrough(g.status == .given).textSelection(.enabled)
                        Text([g.status.title, g.occasion, g.price.map { money($0) } ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let u = URL(string: g.link), !g.link.isEmpty { Link(destination: u) { Image(systemName: "link") } }
                }
            }
            if total > 0 { Text("Do wydania: \(money(total))").font(.rounded(12, .bold)).foregroundStyle(.secondary) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func cycle(_ f: Friend, _ g: GiftItem) {
        var h = f
        var e = h.ext
        guard let i = e.giftList.firstIndex(where: { $0.id == g.id }) else { return }
        let next: GiftStatus = g.status == .idea ? .bought : (g.status == .bought ? .given : .idea)
        e.giftList[i].status = next
        h.ext = e
        store.upsert(h)
        if next == .given { Haptics.success(); celebrate = true } else { Haptics.select() }
    }

    private func loansPanel(_ f: Friend) -> some View {
        let loans = f.ext.loans.sorted { (!$0.returned && $1.returned) }
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "🤝 Pożyczki")
            ForEach(loans) { l in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(l.direction.title): \(l.item)\(l.amount.map { " (\(money($0)))" } ?? "")")
                            .strikethrough(l.returned).textSelection(.enabled)
                        Text(loanLine(l)).font(.rounded(11, .medium)).foregroundStyle(loanOverdue(l) ? Color.red : Color.secondary)
                    }
                    Spacer()
                    if !l.returned {
                        Button("Oddane ✔") { markReturned(f, l) }.font(.rounded(12, .bold)).buttonStyle(.bordered)
                    }
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func loanOverdue(_ l: Loan) -> Bool {
        guard !l.returned, let d = l.due else { return false }
        return daysFromToday(d) < 0
    }
    private func loanLine(_ l: Loan) -> String {
        var s = l.date.formatted(date: .abbreviated, time: .omitted)
        if let d = l.due { s += " · termin: " + d.formatted(date: .abbreviated, time: .omitted) }
        if l.returned { s += " · oddane" }
        return s
    }
    private func markReturned(_ f: Friend, _ l: Loan) {
        var h = f
        var e = h.ext
        if let i = e.loans.firstIndex(where: { $0.id == l.id }) { e.loans[i].returned = true }
        h.ext = e
        store.upsert(h)
        Haptics.success()
        celebrate = true
    }

    private func datesPanel(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "✨ Ważne daty")
            ForEach(f.ext.specialDates) { s in
                HStack {
                    Text(s.title)
                    Spacer()
                    Text(s.date.formatted(date: .abbreviated, time: .omitted) + (s.yearly ? " 🔁" : ""))
                        .font(.rounded(12, .medium)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func relationsPanel(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "🔗 Powiązania")
            ForEach(f.ext.relations) { r in
                if let other = store.friend(r.otherID) {
                    NavigationLink(value: other.id) {
                        HStack(spacing: 10) {
                            Avatar(f: other, size: 36)
                            Text(other.name).font(.rounded(15, .bold))
                            Text(r.label).font(.rounded(13, .medium)).foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                    }.buttonStyle(.plain)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func memoriesPanel(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "📖 Wspomnienia")
            ForEach(f.ext.memories.sorted { $0.date > $1.date }) { m in
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.date.formatted(date: .abbreviated, time: .omitted)).font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    Text(m.text).textSelection(.enabled)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func historyPanel(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "🕰️ Historia kontaktów")
            ForEach(Array(f.ext.interactions.sorted { $0.date > $1.date }.prefix(8))) { i in
                HStack(alignment: .top, spacing: 8) {
                    Text(i.kind.emoji)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(i.kind.title) · " + i.date.formatted(date: .abbreviated, time: .omitted)).font(.rounded(13, .bold))
                        if !i.note.isEmpty { Text(i.note).font(.rounded(13, .regular)).foregroundStyle(.secondary).textSelection(.enabled) }
                    }
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }
}

// MARK: - Szybkie dodawanie (lekkie arkusze)

struct QuickAddSheet: View {
    let kind: QuickAdd
    let friendID: UUID
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var text = ""
    @State private var note = ""
    @State private var interaction: InteractionKind = .message
    @State private var status: GiftStatus = .idea
    @State private var priceText = ""
    @State private var link = ""
    @State private var occasion = ""
    @State private var direction: LoanDirection = .lent
    @State private var hasDue = false
    @State private var due = Date()
    @State private var yearly = true

    var body: some View {
        NavigationStack {
            Form {
                switch kind {
                case .contact:
                    Picker("Rodzaj", selection: $interaction) { ForEach(InteractionKind.allCases) { Text($0.emoji + " " + $0.title).tag($0) } }
                    DatePicker("Data", selection: $date, displayedComponents: .date)
                    TextField("Krótka notatka", text: $note, axis: .vertical)
                case .memory:
                    DatePicker("Data", selection: $date, displayedComponents: .date)
                    TextField("Co się wydarzyło?", text: $text, axis: .vertical).lineLimit(3...8)
                case .gift:
                    TextField("Prezent", text: $text)
                    Picker("Status", selection: $status) { ForEach(GiftStatus.allCases) { Text($0.emoji + " " + $0.title).tag($0) } }
                    TextField("Cena (zł)", text: $priceText).keyboardType(.decimalPad)
                    TextField("Okazja", text: $occasion)
                    TextField("Link", text: $link).textInputAutocapitalization(.never).keyboardType(.URL)
                case .loan:
                    Picker("Kierunek", selection: $direction) { ForEach(LoanDirection.allCases) { Text($0.title).tag($0) } }
                    TextField("Rzecz lub kwota (opis)", text: $text)
                    TextField("Kwota (zł, opcjonalnie)", text: $priceText).keyboardType(.decimalPad)
                    DatePicker("Data", selection: $date, displayedComponents: .date)
                    Toggle("Termin zwrotu", isOn: $hasDue)
                    if hasDue { DatePicker("Termin", selection: $due, displayedComponents: .date) }
                case .date:
                    TextField("Nazwa (np. imieniny, egzamin)", text: $text)
                    DatePicker("Data", selection: $date, displayedComponents: .date)
                    Toggle("Powtarzaj co roku", isOn: $yearly)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AuroraBackground())
            .navigationTitle(kind.title.replacingOccurrences(of: "＋ ", with: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Zapisz") { save() }.disabled(!valid) }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var valid: Bool {
        switch kind {
        case .contact: return true
        default: return !text.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    private var price: Double? { Double(priceText.replacingOccurrences(of: ",", with: ".")) }

    private func save() {
        guard var f = store.friend(friendID) else { dismiss(); return }
        let t = text.trimmingCharacters(in: .whitespaces)
        switch kind {
        case .contact:
            f.logInteraction(interaction, note: note, date: date)
        case .memory:
            var e = f.ext; e.memories.append(Memory(date: date, text: t)); f.ext = e
        case .gift:
            var e = f.ext
            var g = GiftItem(text: t, status: status, price: price, occasion: occasion, link: link)
            g.done = status != .idea
            e.giftList.append(g)
            f.ext = e
        case .loan:
            var e = f.ext
            e.loans.append(Loan(direction: direction, item: t, amount: price, date: date, due: hasDue ? due : nil, returned: false))
            f.ext = e
        case .date:
            var e = f.ext; e.specialDates.append(SpecialDate(title: t, date: date, yearly: yearly)); f.ext = e
        }
        store.upsert(f)
        Haptics.success()
        dismiss()
    }
}

// MARK: - Arkusz „Paszport przyjaźni”

struct PassportSheet: View {
    let friendID: UUID
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var style: CardStyle = .classic
    @State private var url: URL?

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                if let f = store.friend(friendID) {
                    VStack(spacing: 14) {
                        PassportCard(f: f, style: style)
                            .scaleEffect(0.78)
                            .frame(width: 340 * 0.78, height: 540 * 0.78)
                            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                        Picker("Styl", selection: $style) {
                            ForEach(CardStyle.allCases) { Text($0.emoji + " " + $0.title).tag($0) }
                        }
                        .pickerStyle(.menu)
                        if let u = url {
                            ShareLink(item: u) { Label("Udostępnij obraz", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                                .buttonStyle(.borderedProminent).padding(.horizontal, 30)
                        }
                        Text("Karta nie zawiera prywatnych notatek.").font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    }
                    .task(id: style) { url = PassportExporter.png(for: f, style: style) }
                    .onAppear { style = f.ext.cardStyle }
                }
            }
            .navigationTitle("Paszport przyjaźni")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
