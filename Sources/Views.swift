import SwiftUI
import PhotosUI
import ContactsUI
import UniformTypeIdentifiers

extension View {
    func cute() -> some View {
        self.frame(maxWidth: .infinity, alignment: .leading).padding(12)
            .background(.background, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Avatar: View {
    let f: Friend
    var size: CGFloat = 84
    var body: some View {
        ZStack {
            Circle().fill(f.accentColor.opacity(0.2))
            if let d = f.photo, let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Text(f.emoji).font(.system(size: size * 0.45))
            }
        }
        .frame(width: size, height: size).clipShape(Circle())
        .overlay(Circle().stroke(f.accentColor.opacity(0.5), lineWidth: 3))
    }
}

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

// MARK: - Lista
struct ContentView: View {
    @EnvironmentObject var store: Store
    @AppStorage("sort") private var sortRaw = SortMode.name.rawValue
    @State private var query = ""
    @State private var groupFilter = "Wszyscy"
    @State private var editing: Friend?
    @State private var showSettings = false

    var filtered: [Friend] {
        var s = store.friends
        if groupFilter == "⭐ Ulubieni" { s = s.filter { $0.ext.favorite } }
        else if groupFilter != "Wszyscy" { s = s.filter { $0.ext.group == groupFilter } }
        if !query.isEmpty {
            s = s.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.nick.localizedCaseInsensitiveContains(query)
                || $0.ext.group.localizedCaseInsensitiveContains(query) || $0.notes.localizedCaseInsensitiveContains(query) }
        }
        switch SortMode(rawValue: sortRaw) ?? .name {
        case .name: s.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .bday: s.sort { ($0.daysToBirthday ?? 999) < ($1.daysToBirthday ?? 999) }
        case .contact: s.sort { ($0.ext.lastContact ?? .distantPast) < ($1.ext.lastContact ?? .distantPast) }
        case .close: s.sort { $0.ext.closeness > $1.ext.closeness }
        }
        return s.filter { $0.ext.favorite } + s.filter { !$0.ext.favorite }
    }
    var upcoming: [Friend] {
        store.friends.filter { ($0.daysToBirthday ?? 99) <= 30 }.sorted { ($0.daysToBirthday ?? 0) < ($1.daysToBirthday ?? 0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.friends.isEmpty {
                    VStack(spacing: 8) {
                        Text("🧸").font(.system(size: 60))
                        Text("Tu jeszcze pusto.\nKliknij ＋ i dodaj pierwszą osóbkę!").multilineTextAlignment(.center).foregroundStyle(.secondary)
                    }.padding(.top, 80)
                }
                if !upcoming.isEmpty { birthdayStrip }
                chips
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(filtered) { f in NavigationLink(value: f) { card(f) }.buttonStyle(.plain) }
                }.padding()
            }
            .background(Color.pink.opacity(0.08))
            .navigationTitle("Super znajomi 💕")
            .searchable(text: $query, prompt: "Szukaj osóbki")
            .navigationDestination(for: Friend.self) { DetailView(id: $0.id) }
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    Menu {
                        Picker("Sortuj", selection: $sortRaw) {
                            ForEach(SortMode.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
                        }
                    } label: { Image(systemName: "arrow.up.arrow.down.circle") }
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { editing = Friend() } label: { Image(systemName: "plus.circle.fill").font(.title2) }
                }
            }
            .sheet(item: $editing) { EditView(friend: $0) }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    var birthdayStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("🎂 Nadchodzące urodziny").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(upcoming) { f in
                        NavigationLink(value: f) {
                            VStack(spacing: 2) {
                                Avatar(f: f, size: 56)
                                Text(f.name).font(.caption)
                                Text((f.daysToBirthday ?? 0) == 0 ? "dziś!" : "za \(f.daysToBirthday ?? 0) dni")
                                    .font(.caption2.bold()).foregroundStyle(.pink)
                            }
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.padding(.horizontal).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
    }

    var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(["Wszyscy", "⭐ Ulubieni"] + store.groups, id: \.self) { g in
                    Button(g) { groupFilter = g }
                        .font(.subheadline.bold()).padding(.horizontal, 14).padding(.vertical, 6)
                        .background(Capsule().fill(groupFilter == g ? Color.pink : Color.pink.opacity(0.15)))
                        .foregroundStyle(groupFilter == g ? Color.white : Color.primary)
                }
            }.padding(.horizontal)
        }.padding(.top, 6)
    }

    func card(_ f: Friend) -> some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Avatar(f: f)
                if f.ext.favorite { Text("⭐").offset(x: 6, y: -4) }
            }
            Text(f.name).font(.headline).multilineTextAlignment(.center)
            if !f.nick.isEmpty { Text(f.nick).font(.caption).foregroundStyle(.secondary) }
            Text(String(repeating: "❤️", count: f.ext.closeness)).font(.system(size: 9))
            if let d = f.daysToBirthday, d <= 30 {
                Text(d == 0 ? "🎉 dziś urodziny!" : "🎂 za \(d) dni").font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 3).background(Color.purple.opacity(0.15), in: Capsule())
            }
            if let d = f.daysSinceContact, d >= 30 {
                Text("💬 \(d) dni temu").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(.background, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: f.accentColor.opacity(0.25), radius: 8, y: 4)
    }
}

// MARK: - Szczegóły
struct DetailView: View {
    let id: UUID
    @EnvironmentObject var store: Store
    @State private var editing: Friend?

    var body: some View {
        Group {
            if let f = store.friends.first(where: { $0.id == id }) { content(f) } else { Text("Ta osóbka została usunięta") }
        }
        .background(Color.pink.opacity(0.08))
        .navigationBarTitleDisplayMode(.inline)
    }

    func content(_ f: Friend) -> some View {
        ScrollView {
            VStack(spacing: 12) {
                Avatar(f: f, size: 130)
                Text(f.name).font(.title.bold())
                if !f.ext.group.isEmpty { Text("🏷️ \(f.ext.group)").font(.subheadline).foregroundStyle(.secondary) }
                Text(String(repeating: "❤️", count: f.ext.closeness))
                if let d = f.daysToBirthday {
                    Text(d == 0 ? "🎉 dziś urodziny!" : "🎂 za \(d) dni").font(.subheadline.bold())
                        .padding(.horizontal, 12).padding(.vertical, 4).background(Color.purple.opacity(0.15), in: Capsule())
                }
                actions(f)
                Button("✅ Odezwałam się dziś") { var g = f; g.ext.lastContact = Date(); store.upsert(g) }
                    .buttonStyle(.bordered)
                if let d = f.daysSinceContact {
                    Text(d == 0 ? "Gadałyśmy dziś 💕" : "Ostatni kontakt: \(d) dni temu").font(.caption).foregroundStyle(.secondary)
                }
                if f.hasBday {
                    row("🎂 Urodziny", f.bday.formatted(date: .long, time: .omitted))
                    row("🔢 Wiek", f.age.map { "\($0) lat" } ?? "")
                    row("🔮 Znak zodiaku", f.zodiac ?? "")
                }
                row("🏷️ Ksywka", f.nick); row("📱 Telefon", f.phone); row("📸 Instagram", f.insta)
                row("💫 Jak się poznałyśmy", f.met); row("🎨 Ulubiony kolor", f.color)
                row("🍕 Ulubione jedzenie", f.food); row("🧋 Ulubiony napój", f.drink)
                row("🚫 Alergie", f.allergy); row("🎁 Pomysły na prezent", f.gifts); row("📝 Notatki", f.notes)
                ForEach(f.custom) { row("✨ \($0.key)", $0.value) }
                if !f.ext.giftList.isEmpty { gifts(f) }
                if !f.ext.memories.isEmpty { memories(f) }
            }.padding()
        }
        .toolbar { Button("✏️ Edytuj") { editing = f } }
        .sheet(item: $editing) { EditView(friend: $0) }
    }

    func actions(_ f: Friend) -> some View {
        let digits = f.phone.filter { "+0123456789".contains($0) }
        let handle = f.insta.replacingOccurrences(of: "@", with: "").trimmingCharacters(in: .whitespaces)
        return HStack(spacing: 10) {
            if !digits.isEmpty { link("📞 Zadzwoń", "tel:\(digits)", f); link("💬 SMS", "sms:\(digits)", f) }
            if !handle.isEmpty { link("📸 Insta", "https://instagram.com/\(handle)", f) }
        }
    }
    @ViewBuilder func link(_ t: String, _ u: String, _ f: Friend) -> some View {
        if let url = URL(string: u) {
            Link(t, destination: url).font(.subheadline.bold()).padding(.horizontal, 12).padding(.vertical, 8)
                .background(Capsule().fill(f.accentColor.opacity(0.2)))
        }
    }
    @ViewBuilder func row(_ t: String, _ v: String) -> some View {
        if !v.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.caption.bold()).foregroundStyle(.secondary)
                Text(v)
            }.cute()
        }
    }
    func gifts(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🎁 Lista prezentów").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(f.ext.giftList) { g in
                Button {
                    var h = f
                    if let i = h.ext.giftList.firstIndex(where: { $0.id == g.id }) { h.ext.giftList[i].done.toggle(); store.upsert(h) }
                } label: {
                    Label(g.text, systemImage: g.done ? "checkmark.circle.fill" : "circle")
                        .strikethrough(g.done).foregroundStyle(g.done ? Color.secondary : Color.primary)
                }
            }
        }.cute()
    }
    func memories(_ f: Friend) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("📖 Wspomnienia").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(f.ext.memories.sorted { $0.date > $1.date }) { m in
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.date.formatted(date: .abbreviated, time: .omitted)).font(.caption2).foregroundStyle(.secondary)
                    Text(m.text)
                }
            }
        }.cute()
    }
}

// MARK: - Edycja
struct EditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var friend: Friend
    @State private var pick: PhotosPickerItem?
    @State private var confirmDelete = false

    init(friend: Friend) { _friend = State(initialValue: friend) }
    var isNew: Bool { !store.friends.contains { $0.id == friend.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $pick, matching: .images) {
                            VStack { Avatar(f: friend, size: 110); Text("Zmień zdjęcie 📷").font(.caption) }
                        }
                        Spacer()
                    }
                    if friend.photo != nil { Button("Usuń zdjęcie", role: .destructive) { friend.photo = nil } }
                    if isNew { Button("📇 Uzupełnij z kontaktów") { ContactPresenter.shared.present { c in apply(c) } } }
                }
                Section("Podstawy") {
                    TextField("Imię 💖", text: $friend.name)
                    TextField("Ksywka 🏷️", text: $friend.nick)
                    Toggle("Znam urodziny 🎂", isOn: $friend.hasBday)
                    if friend.hasBday { DatePicker("Urodziny", selection: $friend.bday, displayedComponents: .date) }
                    Toggle("⭐ Ulubiony", isOn: $friend.ext.favorite)
                    Stepper("Jak blisko: \(String(repeating: "❤️", count: friend.ext.closeness))", value: $friend.ext.closeness, in: 1...5)
                }
                Section("Grupa i kolor") {
                    TextField("Grupa (np. uni, liceum, rodzina)", text: $friend.ext.group)
                    if !store.groups.isEmpty {
                        Menu("Wybierz istniejącą grupę") {
                            ForEach(store.groups, id: \.self) { g in Button(g) { friend.ext.group = g } }
                        }
                    }
                    HStack {
                        ForEach(0..<Theme.colors.count, id: \.self) { i in
                            Circle().fill(Theme.colors[i]).frame(width: 28, height: 28)
                                .overlay(Circle().stroke(Color.primary, lineWidth: friend.ext.accent == i ? 3 : 0))
                                .onTapGesture { friend.ext.accent = i }
                        }
                    }
                }
                Section("Kontakt") {
                    TextField("Telefon 📱", text: $friend.phone).keyboardType(.phonePad)
                    TextField("Instagram 📸", text: $friend.insta).textInputAutocapitalization(.never)
                    Toggle("Pamiętam ostatni kontakt 💬", isOn: Binding(
                        get: { friend.ext.lastContact != nil },
                        set: { friend.ext.lastContact = $0 ? Date() : nil }))
                    if friend.ext.lastContact != nil {
                        DatePicker("Ostatni kontakt", selection: Binding(
                            get: { friend.ext.lastContact ?? Date() },
                            set: { friend.ext.lastContact = $0 }), displayedComponents: .date)
                    }
                }
                Section("Ulubione") {
                    TextField("Kolor 🎨", text: $friend.color)
                    TextField("Jedzenie 🍕", text: $friend.food)
                    TextField("Napój 🧋", text: $friend.drink)
                    TextField("Alergie / czego nie je 🚫", text: $friend.allergy)
                }
                Section("Jak się poznałyśmy 💫") { TextField("Opowiedz…", text: $friend.met, axis: .vertical).lineLimit(2...5) }
                Section("Pomysły na prezent 🎁") { TextField("Pomysły…", text: $friend.gifts, axis: .vertical).lineLimit(2...6) }
                Section("Lista prezentów ✅") {
                    ForEach($friend.ext.giftList) { $g in
                        Toggle(isOn: $g.done) { TextField("Prezent", text: $g.text) }
                    }.onDelete { friend.ext.giftList.remove(atOffsets: $0) }
                    Button("＋ Dodaj prezent") { friend.ext.giftList.append(GiftItem()) }
                }
                Section("Wspomnienia 📖") {
                    ForEach($friend.ext.memories) { $m in
                        VStack(alignment: .leading) {
                            DatePicker("Data", selection: $m.date, displayedComponents: .date)
                            TextField("Co się wydarzyło?", text: $m.text, axis: .vertical)
                        }
                    }.onDelete { friend.ext.memories.remove(atOffsets: $0) }
                    Button("＋ Dodaj wspomnienie") { friend.ext.memories.append(Memory()) }
                }
                Section("Notatki 📝") { TextField("Notatki…", text: $friend.notes, axis: .vertical).lineLimit(2...8) }
                Section("✨ Własne pola") {
                    ForEach($friend.custom) { $c in
                        HStack { TextField("Nazwa", text: $c.key); Divider(); TextField("Wartość", text: $c.value) }
                    }.onDelete { friend.custom.remove(atOffsets: $0) }
                    Button("＋ Dodaj własne pole") { friend.custom.append(CustomField()) }
                }
                if !isNew { Section { Button("Usuń osóbkę", role: .destructive) { confirmDelete = true } } }
            }
            .navigationTitle(isNew ? "Nowa osóbka" : "Edytuj")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") { store.upsert(friend); dismiss() }
                        .disabled(friend.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: pick) { item in
                Task {
                    if let d = try? await item?.loadTransferable(type: Data.self), let ui = UIImage(data: d) { friend.photo = ui.squareJPEG() }
                }
            }
            .confirmationDialog("Na pewno usunąć?", isPresented: $confirmDelete) {
                Button("Usuń", role: .destructive) { store.delete(friend); dismiss() }
            }
        }
    }

    func apply(_ c: CNContact) {
        let n = "\(c.givenName) \(c.familyName)".trimmingCharacters(in: .whitespaces)
        if !n.isEmpty { friend.name = n }
        if let p = c.phoneNumbers.first?.value.stringValue { friend.phone = p }
        if var b = c.birthday {
            if b.year == nil { b.year = 2000 }
            if let d = Calendar.current.date(from: b) { friend.bday = d; friend.hasBday = true }
        }
        if let d = c.imageData, let ui = UIImage(data: d) { friend.photo = ui.squareJPEG() }
    }
}

// MARK: - Ustawienia
struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @AppStorage("notif") private var notif = true
    @AppStorage("lock") private var lock = false
    @State private var importing = false
    @State private var msg = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Przypomnienia") {
                    Toggle("Powiadomienia o urodzinach 🎂", isOn: $notif)
                        .onChange(of: notif) { _ in Notifier.reschedule(store.friends) }
                    Text("Dostaniesz przypomnienie dzień wcześniej i w dniu urodzin o 9:00.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Prywatność") { Toggle("Blokada Face ID / kodem 🔒", isOn: $lock) }
                Section("Kopia zapasowa") {
                    ShareLink(item: store.exportURL()) { Label("Eksportuj dane", systemImage: "square.and.arrow.up") }
                    Button { importing = true } label: { Label("Importuj z pliku", systemImage: "square.and.arrow.down") }
                    if !msg.isEmpty { Text(msg).font(.caption) }
                }
                Section("Statystyki") {
                    Text("Osóbek: \(store.friends.count) 💕")
                    Text("Ulubionych: \(store.friends.filter { $0.ext.favorite }.count) ⭐")
                    Text("Grup: \(store.groups.count) 🏷️")
                }
            }
            .navigationTitle("Ustawienia")
            .toolbar { Button("Gotowe") { dismiss() } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
                if case .success(let u) = r {
                    let ok = u.startAccessingSecurityScopedResource()
                    defer { if ok { u.stopAccessingSecurityScopedResource() } }
                    if let d = try? Data(contentsOf: u) {
                        let n = store.importData(d)
                        msg = n > 0 ? "Zaimportowano \(n) osóbek ✅" : "Nie udało się odczytać pliku 🥺"
                    }
                }
            }
        }
    }
}
