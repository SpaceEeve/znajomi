import SwiftUI

// MARK: - Wyliczenia

enum CardStyle: String, Codable, CaseIterable, Identifiable {
    case classic, neon, gold, pastel, holo
    var id: String { rawValue }
    var title: String {
        switch self {
        case .classic: return "Klasyczna"
        case .neon: return "Neonowa"
        case .gold: return "Złota"
        case .pastel: return "Pastelowa"
        case .holo: return "Holograficzna"
        }
    }
    var emoji: String {
        switch self {
        case .classic: return "🤍"
        case .neon: return "⚡️"
        case .gold: return "👑"
        case .pastel: return "🍬"
        case .holo: return "🌈"
        }
    }
}

enum InteractionKind: String, Codable, CaseIterable, Identifiable {
    case meeting, call, message, outing
    var id: String { rawValue }
    var title: String {
        switch self {
        case .meeting: return "Spotkanie"
        case .call: return "Telefon"
        case .message: return "Wiadomość"
        case .outing: return "Wspólne wyjście"
        }
    }
    var emoji: String {
        switch self {
        case .meeting: return "☕️"
        case .call: return "📞"
        case .message: return "💬"
        case .outing: return "🎈"
        }
    }
}

enum GiftStatus: String, Codable, CaseIterable, Identifiable {
    case idea, bought, given
    var id: String { rawValue }
    var title: String {
        switch self {
        case .idea: return "Pomysł"
        case .bought: return "Kupione"
        case .given: return "Podarowane"
        }
    }
    var emoji: String {
        switch self {
        case .idea: return "💡"
        case .bought: return "🛍️"
        case .given: return "🎀"
        }
    }
}

enum LoanDirection: String, Codable, CaseIterable, Identifiable {
    case lent, borrowed
    var id: String { rawValue }
    var title: String { self == .lent ? "Pożyczyłam" : "Pożyczono mi" }
}

enum ContactStatus { case none, fresh, soon, overdue }

enum EventKind: String, Hashable {
    case birthday, special, giftReminder, contact
    var emoji: String {
        switch self {
        case .birthday: return "🎂"
        case .special: return "✨"
        case .giftReminder: return "🎁"
        case .contact: return "💬"
        }
    }
}

// MARK: - Struktury pomocnicze

struct CustomField: Codable, Identifiable, Hashable {
    var id = UUID()
    var key = ""
    var value = ""
}

struct Memory: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var text = ""
}

struct Interaction: Codable, Identifiable, Hashable {
    var id = UUID()
    var kind: InteractionKind = .message
    var date = Date()
    var note = ""
}

struct Loan: Codable, Identifiable, Hashable {
    var id = UUID()
    var direction: LoanDirection = .lent
    var item = ""
    var amount: Double? = nil
    var date = Date()
    var due: Date? = nil
    var returned = false
}

struct SpecialDate: Codable, Identifiable, Hashable {
    var id = UUID()
    var title = ""
    var date = Date()
    var yearly = true
}

struct Relation: Codable, Identifiable, Hashable {
    var id = UUID()
    var otherID = UUID()
    var label = ""
}

struct GiftItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var text = ""
    var done = false              // stare pole (zachowane dla zgodności)
    var status: GiftStatus = .idea
    var price: Double? = nil
    var link = ""
    var occasion = ""

    enum CodingKeys: String, CodingKey { case id, text, done, status, price, link, occasion }

    init() {}
    init(text: String, status: GiftStatus = .idea, price: Double? = nil, occasion: String = "", link: String = "") {
        self.text = text; self.status = status; self.price = price; self.occasion = occasion; self.link = link
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(UUID.self, forKey: .id)) ?? UUID()
        text = (try? c.decodeIfPresent(String.self, forKey: .text)) ?? ""
        done = (try? c.decodeIfPresent(Bool.self, forKey: .done)) ?? false
        status = (try? c.decodeIfPresent(GiftStatus.self, forKey: .status)) ?? (done ? .bought : .idea)
        price = try? c.decodeIfPresent(Double.self, forKey: .price)
        link = (try? c.decodeIfPresent(String.self, forKey: .link)) ?? ""
        occasion = (try? c.decodeIfPresent(String.self, forKey: .occasion)) ?? ""
    }
}

// MARK: - Extra (bezpieczne rozszerzanie modelu)

struct Extra: Codable, Hashable {
    var group = ""
    var favorite = false
    var closeness = 3
    var accent = 0
    var lastContact: Date? = nil
    var giftList: [GiftItem] = []
    var memories: [Memory] = []
    // nowe w v2
    var hasPhoto = false
    var isSample = false
    var bdayHasYear = true
    var contactIntervalDays: Int? = nil
    var interactions: [Interaction] = []
    var loans: [Loan] = []
    var specialDates: [SpecialDate] = []
    var relations: [Relation] = []
    var whatsapp = ""
    var tiktok = ""
    var discord = ""
    var email = ""
    var sizes = ""
    var cardStyle: CardStyle = .classic
    var knownSince: Date? = nil

    enum CodingKeys: String, CodingKey {
        case group, favorite, closeness, accent, lastContact, giftList, memories
        case hasPhoto, isSample, bdayHasYear, contactIntervalDays, interactions, loans, specialDates, relations
        case whatsapp, tiktok, discord, email, sizes, cardStyle, knownSince
    }

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ k: CodingKeys, _ def: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: k)) ?? def
        }
        group = get(.group, "")
        favorite = get(.favorite, false)
        closeness = get(.closeness, 3)
        accent = get(.accent, 0)
        lastContact = try? c.decodeIfPresent(Date.self, forKey: .lastContact)
        giftList = get(.giftList, [GiftItem]())
        memories = get(.memories, [Memory]())
        hasPhoto = get(.hasPhoto, false)
        isSample = get(.isSample, false)
        bdayHasYear = get(.bdayHasYear, true)
        contactIntervalDays = try? c.decodeIfPresent(Int.self, forKey: .contactIntervalDays)
        interactions = get(.interactions, [Interaction]())
        loans = get(.loans, [Loan]())
        specialDates = get(.specialDates, [SpecialDate]())
        relations = get(.relations, [Relation]())
        whatsapp = get(.whatsapp, "")
        tiktok = get(.tiktok, "")
        discord = get(.discord, "")
        email = get(.email, "")
        sizes = get(.sizes, "")
        cardStyle = get(.cardStyle, CardStyle.classic)
        knownSince = try? c.decodeIfPresent(Date.self, forKey: .knownSince)
    }
}

// MARK: - Wydarzenia

struct FriendEvent: Identifiable, Hashable {
    let id: String
    let friendID: UUID
    let name: String
    let kind: EventKind
    let title: String
    let body: String
    let date: Date
}

// MARK: - Znajomy

struct Friend: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var nick = ""
    var hasBday = false
    var bday = Date()
    var phone = ""
    var insta = ""
    var met = ""
    var color = ""
    var food = ""
    var drink = ""
    var allergy = ""
    var gifts = ""                 // stare pole - migrowane do giftList przy wczytaniu
    var notes = ""
    var emoji = ["🌸", "🐱", "🦊", "🐻", "🍓", "🌷", "🐰", "🦋"].randomElement()!
    var photo: Data? = nil         // w pamięci tylko przejściowo (zdjęcia leżą w Documents/photos)
    var custom: [CustomField] = []
    var x: Extra? = nil
    var updatedAt: Date? = nil

    var ext: Extra {
        get { x ?? Extra() }
        set { x = newValue }
    }

    var accentColor: Color { Palette.accent(ext.accent) }

    // MARK: urodziny i wiek

    static func nextYearly(_ date: Date, from start: Date) -> Date? {
        let cal = Calendar.current
        let c = cal.dateComponents([.month, .day], from: date)
        let m = DateComponents(month: c.month, day: c.day, hour: 0, minute: 0, second: 0)
        return cal.nextDate(after: start.addingTimeInterval(-1), matching: m, matchingPolicy: .nextTime)
    }

    var daysToBirthday: Int? {
        guard hasBday else { return nil }
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        guard let next = Friend.nextYearly(bday, from: start) else { return nil }
        return cal.dateComponents([.day], from: start, to: next).day
    }

    var age: Int? {
        guard hasBday, ext.bdayHasYear,
              let a = Calendar.current.dateComponents([.year], from: bday, to: Date()).year,
              a > 0, a < 130 else { return nil }
        return a
    }

    var zodiac: String? {
        guard hasBday else { return nil }
        let c = Calendar.current.dateComponents([.month, .day], from: bday)
        let m = c.month ?? 1, d = c.day ?? 1
        let t: [(Int, Int, String)] = [
            (1, 20, "♑ Koziorożec"), (2, 19, "♒ Wodnik"), (3, 21, "♓ Ryby"), (4, 20, "♈ Baran"),
            (5, 21, "♉ Byk"), (6, 21, "♊ Bliźnięta"), (7, 23, "♋ Rak"), (8, 23, "♌ Lew"),
            (9, 23, "♍ Panna"), (10, 23, "♎ Waga"), (11, 22, "♏ Skorpion"), (12, 22, "♐ Strzelec")
        ]
        for (mm, dd, n) in t where m < mm || (m == mm && d < dd) { return n }
        return "♑ Koziorożec"
    }

    // MARK: kontakt

    var daysSinceContact: Int? {
        guard let d = ext.lastContact else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: d), to: cal.startOfDay(for: Date())).day
    }

    var contactDueDate: Date? {
        guard let n = ext.contactIntervalDays, n > 0, let last = ext.lastContact else { return nil }
        let cal = Calendar.current
        return cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: last))
    }

    var contactStatus: ContactStatus {
        guard let n = ext.contactIntervalDays, n > 0, let days = daysSinceContact else { return .none }
        let r = Double(days) / Double(n)
        if r < 0.7 { return .fresh }
        return r < 1 ? .soon : .overdue
    }

    /// Filtr „Do odezwania się”: własny interwał albo (bez interwału) 30+ dni od kontaktu.
    var needsContact: Bool {
        switch contactStatus {
        case .overdue, .soon: return true
        case .fresh: return false
        case .none: return ext.contactIntervalDays == nil && (daysSinceContact ?? 0) >= 30
        }
    }

    mutating func logInteraction(_ kind: InteractionKind, note: String = "", date: Date = Date()) {
        var e = ext
        e.interactions.append(Interaction(kind: kind, date: date, note: note))
        if let last = e.lastContact { e.lastContact = max(last, date) } else { e.lastContact = date }
        ext = e
    }

    // MARK: wydarzenia (kalendarz + powiadomienia)

    func events(horizonDays: Int = 366, now: Date = Date()) -> [FriendEvent] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        guard let end = cal.date(byAdding: .day, value: horizonDays, to: start) else { return [] }
        var out: [FriendEvent] = []

        if hasBday, let b = Friend.nextYearly(bday, from: start), b < end {
            var title = "🎂 Urodziny: \(name)"
            if ext.bdayHasYear, let y = cal.dateComponents([.year], from: bday, to: b).year, y > 0 {
                title += " (\(y) lat)"
            }
            out.append(FriendEvent(id: "\(id)-bday", friendID: id, name: name, kind: .birthday,
                                   title: title, body: "Złóż życzenia 💕", date: b))
            if let w = cal.date(byAdding: .day, value: -7, to: b), w >= start {
                out.append(FriendEvent(id: "\(id)-gift", friendID: id, name: name, kind: .giftReminder,
                                       title: "🎁 Za tydzień urodziny: \(name)", body: "Najwyższy czas pomyśleć o prezencie!", date: w))
            }
        }

        for s in ext.specialDates {
            let d: Date?
            if s.yearly {
                d = Friend.nextYearly(s.date, from: start)
            } else {
                let sd = cal.startOfDay(for: s.date)
                d = sd >= start ? sd : nil
            }
            if let d = d, d < end {
                out.append(FriendEvent(id: "\(id)-sd-\(s.id)", friendID: id, name: name, kind: .special,
                                       title: "✨ \(s.title): \(name)", body: "Dziś: \(s.title)", date: d))
            }
        }

        if let due = contactDueDate {
            let tomorrow = cal.date(byAdding: .day, value: 1, to: start) ?? start
            let d = due >= start ? due : tomorrow
            if d < end {
                out.append(FriendEvent(id: "\(id)-contact", friendID: id, name: name, kind: .contact,
                                       title: "💬 Odezwij się do: \(name)", body: "Minęło trochę czasu od ostatniego kontaktu.", date: d))
            }
        }
        return out
    }

    // MARK: wyszukiwanie

    static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pl_PL"))
    }

    var searchIndex: String {
        var p: [String] = [name, nick, phone, insta, met, color, food, drink, allergy, gifts, notes,
                           ext.group, ext.sizes, ext.whatsapp, ext.tiktok, ext.discord, ext.email]
        p += custom.flatMap { [$0.key, $0.value] }
        p += ext.giftList.flatMap { [$0.text, $0.occasion, $0.link] }
        p += ext.memories.map { $0.text }
        p += ext.loans.map { $0.item }
        p += ext.specialDates.map { $0.title }
        p += ext.relations.map { $0.label }
        p += ext.interactions.map { $0.note }
        return Friend.fold(p.joined(separator: " "))
    }

    // MARK: migracja starych danych

    /// Zwraca true, jeśli coś zmieniono (np. tekst `gifts` przeniesiony na listę prezentów).
    mutating func migrateLegacy() -> Bool {
        var changed = false
        let trimmed = gifts.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            let seps = CharacterSet(charactersIn: "\n;")
            let junk = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-•*"))
            var e = ext
            for part in trimmed.components(separatedBy: seps) {
                let t = part.trimmingCharacters(in: junk)
                if !t.isEmpty { e.giftList.append(GiftItem(text: t)) }
            }
            ext = e
            gifts = ""
            changed = true
        }
        return changed
    }
}
