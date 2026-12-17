import SwiftUI
import PhotosUI
import ContactsUI

struct EditFriendView: View {
    @EnvironmentObject var store: Store
    @AppStorage("tone") private var tone = "warm"
    @Environment(\.dismiss) private var dismiss
    @State var friend: Friend
    @State private var pick: PhotosPickerItem?
    @State private var confirmDelete = false
    @State private var customInterval: Bool
    @State private var emojiText = ""

    private static let emojis = ["🌸", "🐱", "🦊", "🐻", "🍓", "🌷", "🐰", "🦋", "🐼", "🐶", "🐸", "🦄",
                                 "🌈", "⭐️", "🍑", "🍒", "🌻", "🍀", "🎧", "📚", "🎨", "⚽️", "🎮", "☕️"]
    private static let presets = [7, 14, 30, 60, 90]
    private static let templates = ["Rozmiar koszulki", "Rozmiar buta", "Kawa/mleko", "Ulubiony zapach", "Ulubiony kwiat",
                                    "Zwierzak", "Adres/miasto", "MBTI", "Czego nie lubi", "Ulubiona piosenka"]

    init(friend: Friend) {
        _friend = State(initialValue: friend)
        let n = friend.ext.contactIntervalDays
        _customInterval = State(initialValue: n != nil && !EditFriendView.presets.contains(n ?? 0))
    }

    private var isNew: Bool { !store.friends.contains { $0.id == friend.id } }
    private var others: [Friend] { store.friends.filter { $0.id != friend.id } }
    private var hasPhoto: Bool { friend.photo != nil || friend.ext.hasPhoto }

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                Form {
                    photoSection
                    basicsSection
                    lookSection
                    contactSection
                    Group {
                        favoritesSection
                        metSection
                        giftsSection
                        memoriesSection
                        interactionsSection
                    }
                    Group {
                        datesSection
                        loansSection
                        relationsSection
                        notesSection
                        customSection
                        deleteSection
                    }
                }
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(isNew ? Copy.newTitle : "Edytuj")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") { save() }
                        .disabled(friend.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: pick) { item in
                Task {
                    if let d = try? await item?.loadTransferable(type: Data.self), let ui = UIImage(data: d) {
                        friend.photo = ui.squareJPEG()
                        var e = friend.ext
                        e.hasPhoto = true
                        friend.ext = e
                    }
                }
            }
            .confirmationDialog("Na pewno usunąć?", isPresented: $confirmDelete) {
                Button("Usuń", role: .destructive) { store.delete(friend); Haptics.warning(); dismiss() }
            }
        }
    }

    // MARK: sekcje

    private var photoSection: some View {
        Section {
            HStack {
                Spacer()
                PhotosPicker(selection: $pick, matching: .images) {
                    VStack(spacing: 4) {
                        Avatar(f: friend, size: 110, animated: false)
                        Text("Zmień zdjęcie 📷").font(.caption)
                    }
                }
                Spacer()
            }
            if hasPhoto {
                Button("Usuń zdjęcie", role: .destructive) {
                    friend.photo = nil
                    var e = friend.ext
                    e.hasPhoto = false
                    friend.ext = e
                }
            }
            if isNew {
                Button("📇 Uzupełnij z kontaktów") { ContactPresenter.shared.present { c in apply(c) } }
            }
        }
    }

    private var basicsSection: some View {
        Section("Podstawy") {
            TextField("Imię 💖", text: $friend.name)
            TextField("Ksywka 🏷️", text: $friend.nick)
            Toggle("Znam urodziny 🎂", isOn: $friend.hasBday)
            if friend.hasBday {
                DatePicker("Urodziny", selection: $friend.bday, displayedComponents: .date)
                Toggle("Znam rok urodzenia", isOn: $friend.ext.bdayHasYear)
            }
            Toggle("⭐ Ulubiony", isOn: $friend.ext.favorite)
            Stepper("Jak blisko: \(String(repeating: "❤️", count: friend.ext.closeness))", value: $friend.ext.closeness, in: 1...5)
            VStack(alignment: .leading, spacing: 8) {
                Text("Emoji (gdy brak zdjęcia)").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                    ForEach(EditFriendView.emojis, id: \.self) { e in
                        Text(e).font(.system(size: 26))
                            .padding(3)
                            .background(friend.emoji == e ? Color.accentColor.opacity(0.3) : Color.clear, in: Circle())
                            .onTapGesture { friend.emoji = e; Haptics.select() }
                    }
                }
                TextField("Własny emoji", text: $emojiText)
                    .onChange(of: emojiText) { v in
                        if let c = v.first { friend.emoji = String(c) }
                    }
            }
        }
    }

    private var lookSection: some View {
        Section("Grupa i wygląd") {
            TextField("Grupa (np. uni, liceum, rodzina)", text: $friend.ext.group)
            if !store.groups.isEmpty {
                Menu("Wybierz istniejącą grupę") {
                    ForEach(store.groups, id: \.self) { g in Button(g) { friend.ext.group = g } }
                }
            }
            Picker("Styl karty", selection: $friend.ext.cardStyle) {
                ForEach(CardStyle.allCases) { Text($0.emoji + " " + $0.title).tag($0) }
            }
            HStack {
                ForEach(0..<Palette.accents.count, id: \.self) { i in
                    Circle().fill(Palette.accents[i]).frame(width: 28, height: 28)
                        .overlay(Circle().stroke(Color.primary, lineWidth: friend.ext.accent == i ? 3 : 0))
                        .onTapGesture { friend.ext.accent = i; Haptics.select() }
                }
            }
        }
    }

    private var contactSection: some View {
        Section("Kontakt") {
            Group {
                TextField("Telefon 📱", text: $friend.phone).keyboardType(.phonePad)
                TextField("E-mail ✉️", text: $friend.ext.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("Instagram 📸", text: $friend.insta).textInputAutocapitalization(.never)
                TextField("WhatsApp 🟢 (numer, jeśli inny)", text: $friend.ext.whatsapp).keyboardType(.phonePad)
                TextField("TikTok 🎵", text: $friend.ext.tiktok).textInputAutocapitalization(.never)
                TextField("Discord 🎮", text: $friend.ext.discord).textInputAutocapitalization(.never)
            }
            Picker("Przypominaj o kontakcie", selection: intervalBinding) {
                Text("Wyłączone").tag(0)
                ForEach(EditFriendView.presets, id: \.self) { Text("Co \($0) dni").tag($0) }
                Text("Własny…").tag(-1)
            }
            if customInterval {
                Stepper(value: customValue, in: 1...365) { Text("Co \(friend.ext.contactIntervalDays ?? 21) dni") }
            }
            Toggle("Pamiętam ostatni kontakt 💬", isOn: Binding(
                get: { friend.ext.lastContact != nil },
                set: { friend.ext.lastContact = $0 ? Date() : nil }))
            if friend.ext.lastContact != nil {
                DatePicker("Ostatni kontakt", selection: Binding(
                    get: { friend.ext.lastContact ?? Date() },
                    set: { friend.ext.lastContact = $0 }), displayedComponents: .date)
            }
        }
    }

    private var favoritesSection: some View {
        Section("Ulubione") {
            TextField("Kolor 🎨", text: $friend.color)
            TextField("Jedzenie 🍕", text: $friend.food)
            TextField("Napój 🧋", text: $friend.drink)
            TextField("Alergie / czego nie je 🚫", text: $friend.allergy)
            TextField("Rozmiary 👕", text: $friend.ext.sizes)
        }
    }

    private var metSection: some View {
        Section(Copy.metTitle) {
            TextField("Opowiedz…", text: $friend.met, axis: .vertical).lineLimit(2...5)
            Toggle("Znamy się od… 📅", isOn: Binding(
                get: { friend.ext.knownSince != nil },
                set: { friend.ext.knownSince = $0 ? Date() : nil }))
            if friend.ext.knownSince != nil {
                DatePicker("Od kiedy", selection: Binding(
                    get: { friend.ext.knownSince ?? Date() },
                    set: { friend.ext.knownSince = $0 }), displayedComponents: .date)
            }
        }
    }

    private var giftsSection: some View {
        Section("Lista prezentów 🎁") {
            ForEach($friend.ext.giftList) { $g in
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Prezent", text: $g.text)
                    HStack {
                        Picker("Status", selection: $g.status) {
                            ForEach(GiftStatus.allCases) { Text($0.emoji + " " + $0.title).tag($0) }
                        }.labelsHidden()
                        TextField("Cena zł", text: priceBinding($g)).keyboardType(.decimalPad)
                    }
                    TextField("Okazja", text: $g.occasion)
                    TextField("Link", text: $g.link).textInputAutocapitalization(.never).keyboardType(.URL)
                }
            }
            .onDelete { friend.ext.giftList.remove(atOffsets: $0) }
            Button("＋ Dodaj prezent") { friend.ext.giftList.append(GiftItem()) }
        }
    }

    private var memoriesSection: some View {
        Section("Wspomnienia 📖") {
            ForEach($friend.ext.memories) { $m in
                VStack(alignment: .leading) {
                    DatePicker("Data", selection: $m.date, displayedComponents: .date)
                    TextField("Co się wydarzyło?", text: $m.text, axis: .vertical)
                }
            }
            .onDelete { friend.ext.memories.remove(atOffsets: $0) }
            Button("＋ Dodaj wspomnienie") { friend.ext.memories.append(Memory()) }
        }
    }

    private var interactionsSection: some View {
        Section("Historia kontaktów 🕰️") {
            ForEach($friend.ext.interactions) { $i in
                VStack(alignment: .leading) {
                    Picker("Rodzaj", selection: $i.kind) { ForEach(InteractionKind.allCases) { Text($0.emoji + " " + $0.title).tag($0) } }
                    DatePicker("Data", selection: $i.date, displayedComponents: .date)
                    TextField("Notatka", text: $i.note)
                }
            }
            .onDelete { friend.ext.interactions.remove(atOffsets: $0) }
            Button("＋ Dodaj kontakt") { friend.logInteraction(.meeting) }
        }
    }

    private var datesSection: some View {
        Section("Ważne daty ✨") {
            ForEach($friend.ext.specialDates) { $s in
                VStack(alignment: .leading) {
                    TextField("Nazwa (np. imieniny, egzamin)", text: $s.title)
                    DatePicker("Data", selection: $s.date, displayedComponents: .date)
                    Toggle("Powtarzaj co roku", isOn: $s.yearly)
                }
            }
            .onDelete { friend.ext.specialDates.remove(atOffsets: $0) }
            Button("＋ Dodaj datę") { friend.ext.specialDates.append(SpecialDate()) }
        }
    }

    private var loansSection: some View {
        Section("Pożyczki 🤝") {
            ForEach($friend.ext.loans) { $l in
                VStack(alignment: .leading, spacing: 6) {
                    Picker("Kierunek", selection: $l.direction) { ForEach(LoanDirection.allCases) { Text($0.title).tag($0) } }
                    TextField("Rzecz lub opis", text: $l.item)
                    TextField("Kwota zł (opcjonalnie)", text: amountBinding($l)).keyboardType(.decimalPad)
                    DatePicker("Data", selection: $l.date, displayedComponents: .date)
                    Toggle("Termin zwrotu", isOn: Binding(get: { l.due != nil }, set: { l.due = $0 ? Date() : nil }))
                    if l.due != nil {
                        DatePicker("Termin", selection: Binding(get: { l.due ?? Date() }, set: { l.due = $0 }), displayedComponents: .date)
                    }
                    Toggle("Oddane", isOn: $l.returned)
                }
            }
            .onDelete { friend.ext.loans.remove(atOffsets: $0) }
            Button("＋ Dodaj pożyczkę") { friend.ext.loans.append(Loan()) }
        }
    }

    private var relationsSection: some View {
        Section("Powiązania 🔗") {
            ForEach($friend.ext.relations) { $r in
                HStack {
                    Picker("Osoba", selection: $r.otherID) {
                        ForEach(others) { Text($0.name).tag($0.id) }
                    }.labelsHidden()
                    TextField("Relacja (np. partner)", text: $r.label)
                }
            }
            .onDelete { friend.ext.relations.remove(atOffsets: $0) }
            Button("＋ Dodaj powiązanie") {
                if let first = others.first { friend.ext.relations.append(Relation(otherID: first.id, label: "")) }
            }
            .disabled(others.isEmpty)
        }
    }

    private var notesSection: some View {
        Section("Notatki 📝") {
            TextField("Notatki…", text: $friend.notes, axis: .vertical).lineLimit(2...8)
        }
    }

    private var customSection: some View {
        Section("✨ Własne pola") {
            ForEach($friend.custom) { $c in
                HStack { TextField("Nazwa", text: $c.key); Divider(); TextField("Wartość", text: $c.value) }
            }
            .onDelete { friend.custom.remove(atOffsets: $0) }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EditFriendView.templates, id: \.self) { t in
                        Button(t) { friend.custom.append(CustomField(key: t, value: "")); Haptics.tap() }
                            .font(.caption.bold()).buttonStyle(.bordered)
                    }
                }
            }
            Button("＋ Dodaj własne pole") { friend.custom.append(CustomField()) }
        }
    }

    @ViewBuilder private var deleteSection: some View {
        if !isNew {
            Section { Button("Usuń osobę", role: .destructive) { confirmDelete = true } }
        }
    }

    // MARK: bindingi pomocnicze

    private var intervalBinding: Binding<Int> {
        Binding(
            get: { customInterval ? -1 : (friend.ext.contactIntervalDays ?? 0) },
            set: { v in
                if v == -1 {
                    customInterval = true
                    if friend.ext.contactIntervalDays == nil || EditFriendView.presets.contains(friend.ext.contactIntervalDays ?? 0) {
                        friend.ext.contactIntervalDays = 21
                    }
                } else {
                    customInterval = false
                    friend.ext.contactIntervalDays = v == 0 ? nil : v
                }
            })
    }

    private var customValue: Binding<Int> {
        Binding(get: { friend.ext.contactIntervalDays ?? 21 }, set: { friend.ext.contactIntervalDays = $0 })
    }

    private func priceBinding(_ g: Binding<GiftItem>) -> Binding<String> {
        Binding(
            get: { g.wrappedValue.price.map { $0.truncatingRemainder(dividingBy: 1) == 0 ? String(Int($0)) : String($0) } ?? "" },
            set: { g.wrappedValue.price = Double($0.replacingOccurrences(of: ",", with: ".")) })
    }

    private func amountBinding(_ l: Binding<Loan>) -> Binding<String> {
        Binding(
            get: { l.wrappedValue.amount.map { $0.truncatingRemainder(dividingBy: 1) == 0 ? String(Int($0)) : String($0) } ?? "" },
            set: { l.wrappedValue.amount = Double($0.replacingOccurrences(of: ",", with: ".")) })
    }

    // MARK: akcje

    private func apply(_ c: CNContact) {
        let n = "\(c.givenName) \(c.familyName)".trimmingCharacters(in: .whitespaces)
        if !n.isEmpty { friend.name = n }
        if let p = c.phoneNumbers.first?.value.stringValue { friend.phone = p }
        if let m = c.emailAddresses.first?.value { friend.ext.email = m as String }
        if var b = c.birthday {
            let hasYear = b.year != nil
            if !hasYear { b.year = 2000 }
            if let d = Calendar.current.date(from: b) {
                friend.bday = d
                friend.hasBday = true
                friend.ext.bdayHasYear = hasYear
            }
        }
        if let d = c.imageData, let ui = UIImage(data: d) {
            friend.photo = ui.squareJPEG()
            friend.ext.hasPhoto = true
        }
    }

    private func save() {
        var g = friend
        g.name = g.name.trimmingCharacters(in: .whitespaces)
        var e = g.ext
        e.giftList.removeAll { $0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        e.memories.removeAll { $0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        e.specialDates.removeAll { $0.title.trimmingCharacters(in: .whitespaces).isEmpty }
        e.loans.removeAll { $0.item.trimmingCharacters(in: .whitespaces).isEmpty }
        for i in e.giftList.indices { e.giftList[i].done = e.giftList[i].status != .idea }
        g.ext = e
        g.custom.removeAll { $0.key.trimmingCharacters(in: .whitespaces).isEmpty && $0.value.trimmingCharacters(in: .whitespaces).isEmpty }
        store.upsert(g)
        Haptics.success()
        dismiss()
    }
}
