import SwiftUI
import UIKit
import UserNotifications
import UniformTypeIdentifiers

// MARK: - Informacje o aplikacji

enum AppInfo {
    static var versionString: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(v) (build \(b))"
    }
}

// MARK: - Haptyka

enum Haptics {
    static var enabled: Bool { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }
    static func tap() { guard enabled else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { guard enabled else { return }; UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func heavy() { guard enabled else { return }; UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func select() { guard enabled else { return }; UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { guard enabled else { return }; UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { guard enabled else { return }; UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

// MARK: - Ton językowy (ciepły / neutralny)

enum Copy {
    static var warm: Bool { (UserDefaults.standard.string(forKey: "tone") ?? "warm") != "neutral" }

    static func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        if n == 1 { return one }
        let m10 = n % 10, m100 = n % 100
        if (2...4).contains(m10) && !(12...14).contains(m100) { return few }
        return many
    }
    static func people(_ n: Int) -> String {
        warm ? plural(n, "osóbka", "osóbki", "osóbek") : plural(n, "osoba", "osoby", "osób")
    }
    static func subtitle(_ n: Int) -> String {
        n == 0 ? (warm ? "Twoja książka serduszek" : "Twoi znajomi")
               : (warm ? "\(n) \(people(n)) w sercu 💗" : "\(n) \(people(n))")
    }
    static var newTitle: String { warm ? "Nowa osóbka" : "Nowa osoba" }
    static var talkedToday: String { warm ? "✅ Odezwałam się dziś" : "✅ Kontakt dziś" }
    static var metTitle: String { warm ? "Jak się poznałyśmy 💫" : "Jak się poznaliśmy" }
    static var searchPrompt: String { warm ? "Szukaj osóbki" : "Szukaj" }
    static var emptyList: String { warm ? "Tu jeszcze pusto.\nKliknij ＋ i dodaj pierwszą osóbkę!" : "Brak znajomych.\nDodaj pierwszą osobę przyciskiem ＋." }
    static func lastContact(_ days: Int) -> String {
        if days == 0 { return warm ? "Gadałyśmy dziś 💕" : "Kontakt dziś" }
        return "Ostatni kontakt: \(days) dni temu"
    }
}

// MARK: - Zdjęcia (osobne pliki + cache w pamięci)

enum PhotoStore {
    static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 300
        return c
    }()

    static let dir: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let u = docs.appendingPathComponent("photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()

    static func url(_ id: UUID) -> URL { dir.appendingPathComponent("\(id.uuidString).jpg") }

    static func image(_ id: UUID) -> UIImage? {
        let key = id.uuidString as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let d = try? Data(contentsOf: url(id)), let img = UIImage(data: d) else { return nil }
        cache.setObject(img, forKey: key)
        return img
    }

    static func data(_ id: UUID) -> Data? { try? Data(contentsOf: url(id)) }

    static func write(_ d: Data, id: UUID) {
        try? d.write(to: url(id), options: .atomic)
        cache.removeObject(forKey: id.uuidString as NSString)
    }

    static func delete(_ id: UUID) {
        try? FileManager.default.removeItem(at: url(id))
        cache.removeObject(forKey: id.uuidString as NSString)
    }

    static func totalBytes() -> Int {
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        return files.reduce(0) { $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
    }
}

extension UIImage {
    /// Kadruje do kwadratu i zmniejsza (miniatura do profilu).
    func squareJPEG(_ side: CGFloat = 400) -> Data? {
        let m = min(size.width, size.height)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let r = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: fmt)
        let s = side / m
        return r.jpegData(withCompressionQuality: 0.8) { _ in
            draw(in: CGRect(x: -(size.width - m) / 2 * s, y: -(size.height - m) / 2 * s,
                            width: size.width * s, height: size.height * s))
        }
    }
}

func formatBytes(_ n: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file)
}

// MARK: - Powiadomienia (maks. 60 najbliższych zdarzeń)

enum Notifier {
    static func ask() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// Wywołuj przy starcie, po powrocie z tła i po każdej zmianie danych.
    static func reschedule(_ friends: [Friend]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let d = UserDefaults.standard
        guard d.object(forKey: "notif") as? Bool ?? true else { return }
        let hour = d.object(forKey: "notifHour") as? Int ?? 9
        let week = d.object(forKey: "notifWeek") as? Bool ?? true
        let contact = d.object(forKey: "notifContact") as? Bool ?? true
        let cal = Calendar.current
        let now = Date()

        var items: [(date: Date, id: String, title: String, body: String)] = []
        for f in friends where !f.name.isEmpty {
            for e in f.events(horizonDays: 400, now: now) {
                if e.kind == .giftReminder && !week { continue }
                if e.kind == .contact && !contact { continue }
                guard let fire = cal.date(bySettingHour: hour, minute: 0, second: 0, of: e.date), fire > now else { continue }
                items.append((fire, e.id, e.title, e.body))
            }
        }
        items.sort { $0.date < $1.date }

        for it in items.prefix(60) {
            let content = UNMutableNotificationContent()
            content.title = it.title
            content.body = it.body
            content.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: it.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: it.id, content: content, trigger: trigger))
        }
    }
}

// MARK: - Kopia zapasowa, import z podglądem i CSV

struct DataDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct ImportPreview {
    var added: [Friend] = []
    var updated: [Friend] = []
    var unchanged = 0
    var total: Int { added.count + updated.count + unchanged }
    var toApply: [Friend] { added + updated }
}

enum Backup {
    /// Jeden samodzielny plik: zdjęcia dołączone jako Base64 (pole `photo`), jak w starych kopiach.
    static func encode(_ friends: [Friend]) -> Data? {
        let list = friends.map { f -> Friend in
            var g = f
            if g.ext.hasPhoto, g.photo == nil { g.photo = PhotoStore.data(f.id) }
            return g
        }
        return try? JSONEncoder().encode(list)
    }

    private static func normalizedForCompare(_ f: Friend) -> Friend {
        var g = f
        var e = g.ext
        e.hasPhoto = e.hasPhoto || g.photo != nil
        g.ext = e
        g.photo = nil
        g.updatedAt = nil
        return g
    }

    /// Scalanie po `updatedAt`: nowsza wersja wygrywa. Brak dat (stare kopie) + różna treść = wygrywa import.
    static func preview(data: Data, existing: [Friend]) -> ImportPreview? {
        guard var list = try? JSONDecoder().decode([Friend].self, from: data) else { return nil }
        var p = ImportPreview()
        for i in list.indices { _ = list[i].migrateLegacy() }
        for f in list {
            guard let ex = existing.first(where: { $0.id == f.id }) else { p.added.append(f); continue }
            let fi = f.updatedAt ?? .distantPast
            let ei = ex.updatedAt ?? .distantPast
            if fi > ei {
                p.updated.append(f)
            } else if fi == ei {
                if normalizedForCompare(f) == normalizedForCompare(ex) { p.unchanged += 1 } else { p.updated.append(f) }
            } else {
                p.unchanged += 1
            }
        }
        return p
    }

    // CSV: UTF-8 z BOM i średnikami (polski Excel otwiera bez kreatora)
    static func csv(_ friends: [Friend]) -> Data {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        func q(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let header = ["Imię", "Ksywka", "Grupa", "Urodziny", "Telefon", "E-mail", "Instagram", "WhatsApp", "TikTok", "Discord",
                      "Jak się poznaliśmy", "Kolor", "Jedzenie", "Napój", "Alergie", "Rozmiary", "Bliskość", "Ulubiony",
                      "Ostatni kontakt", "Notatki"]
        var lines = [header.map(q).joined(separator: ";")]
        for f in friends.sorted(by: { $0.name.localizedCompare($1.name) == .orderedAscending }) {
            let e = f.ext
            let cols: [String] = [
                f.name, f.nick, e.group,
                f.hasBday ? (e.bdayHasYear ? df.string(from: f.bday) : String(df.string(from: f.bday).dropFirst(5))) : "",
                f.phone, e.email, f.insta, e.whatsapp, e.tiktok, e.discord,
                f.met, f.color, f.food, f.drink, f.allergy, e.sizes, "\(e.closeness)", e.favorite ? "tak" : "",
                e.lastContact.map { df.string(from: $0) } ?? "", f.notes
            ]
            lines.append(cols.map(q).joined(separator: ";"))
        }
        let text = "\u{FEFF}" + lines.joined(separator: "\r\n")
        return text.data(using: .utf8) ?? Data()
    }
}

// MARK: - Dane przykładowe (do testów, usuwane jednym przyciskiem)

enum SampleData {
    static func make() -> [Friend] {
        let cal = Calendar.current
        let now = Date()
        func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: now) ?? now }
        func birthday(in n: Int, year: Int) -> Date {
            let t = day(n)
            var c = cal.dateComponents([.month, .day], from: t)
            c.year = year
            return cal.date(from: c) ?? t
        }
        let ids = (0..<6).map { _ in UUID() }

        func base(_ i: Int, _ name: String, _ nick: String, _ emoji: String, _ group: String,
                  _ close: Int, _ accent: Int, _ bdayIn: Int, _ year: Int) -> Friend {
            var f = Friend()
            f.id = ids[i]
            f.name = name; f.nick = nick; f.emoji = emoji
            f.hasBday = true
            f.bday = birthday(in: bdayIn, year: year)
            f.updatedAt = now
            var e = Extra()
            e.group = group; e.closeness = close; e.accent = accent; e.isSample = true
            f.ext = e
            return f
        }

        var kasia = base(0, "Kasia", "Kasiula", "🌸", "Uni", 5, 0, 6, 2003)
        kasia.phone = "+48 600 100 200"; kasia.insta = "kasiula.pl"
        kasia.food = "sushi"; kasia.drink = "matcha latte"; kasia.color = "pudrowy róż"
        kasia.allergy = "orzechy"; kasia.met = "Pierwszy dzień na uni 🎓"
        kasia.notes = "Uwielbia koty i wieczory z planszówkami."
        var e0 = kasia.ext
        e0.favorite = true; e0.knownSince = day(-1100); e0.lastContact = day(-3); e0.contactIntervalDays = 14; e0.sizes = "S / 38"
        e0.giftList = [GiftItem(text: "Kubek z kotem", status: .idea, price: 39, occasion: "Urodziny"),
                       GiftItem(text: "Zestaw herbat", status: .bought, price: 59, occasion: "Urodziny")]
        e0.memories = [Memory(date: day(-120), text: "Wypad nad jezioro po sesji ☀️")]
        e0.interactions = [Interaction(kind: .meeting, date: day(-3), note: "Kawa po zajęciach")]
        e0.loans = [Loan(direction: .borrowed, item: "Książka „Mały Książę”", amount: nil, date: day(-20), due: day(10), returned: false)]
        e0.specialDates = [SpecialDate(title: "Rocznica poznania", date: day(-400), yearly: true)]
        e0.relations = [Relation(otherID: ids[1], label: "współlokatorka")]
        e0.cardStyle = .gold
        kasia.ext = e0

        var ola = base(1, "Ola", "Olcia", "🦋", "Uni", 4, 1, 40, 2002)
        ola.insta = "ola.gram"; ola.drink = "chai"; ola.color = "lawendowy"
        var e1 = ola.ext
        e1.knownSince = day(-760); e1.lastContact = day(-45); e1.contactIntervalDays = 30; e1.whatsapp = "+48 601 200 300"
        e1.giftList = [GiftItem(text: "Planner na 2027", status: .idea, price: 49, occasion: "Urodziny")]
        e1.relations = [Relation(otherID: ids[0], label: "współlokatorka")]
        e1.specialDates = [SpecialDate(title: "Imieniny", date: day(25), yearly: true)]
        ola.ext = e1

        var michal = base(2, "Michał", "Misiek", "🐻", "Liceum", 3, 2, 95, 2001)
        michal.food = "pizza"; michal.drink = "cola zero"; michal.notes = "Gra w squasha we wtorki."
        var e2 = michal.ext
        e2.knownSince = day(-2900); e2.lastContact = day(-12)
        e2.loans = [Loan(direction: .lent, item: "Pożyczka na bilet", amount: 50, date: day(-30), due: day(-2), returned: false)]
        e2.relations = [Relation(otherID: ids[3], label: "rodzeństwo")]
        michal.ext = e2

        var zuzia = base(3, "Zuzia", "Zuza", "🐰", "Liceum", 4, 3, 150, 2001)
        zuzia.phone = "+48 602 300 400"; zuzia.allergy = "laktoza"; zuzia.drink = "kawa owsiana"
        var e3 = zuzia.ext
        e3.knownSince = day(-2500); e3.lastContact = day(-8); e3.contactIntervalDays = 21; e3.email = "zuzia@example.com"
        e3.relations = [Relation(otherID: ids[2], label: "rodzeństwo")]
        e3.cardStyle = .pastel
        zuzia.ext = e3

        var bartek = base(4, "Bartek", "", "🦊", "Praca", 2, 4, 210, 1999)
        bartek.food = "burgery"; bartek.notes = "Polecił super podcast o finansach."
        var e4 = bartek.ext
        e4.lastContact = day(-80)
        e4.specialDates = [SpecialDate(title: "Egzamin", date: day(20), yearly: false)]
        e4.cardStyle = .neon
        bartek.ext = e4

        var mama = base(5, "Mama", "Mamusia", "🌷", "Rodzina", 5, 6, 270, 1972)
        mama.phone = "+48 603 400 500"; mama.color = "żółty"; mama.drink = "herbata z cytryną"
        var e5 = mama.ext
        e5.favorite = true; e5.knownSince = day(-7300); e5.lastContact = day(-1); e5.contactIntervalDays = 7
        e5.giftList = [GiftItem(text: "Bilety do teatru", status: .idea, price: 160, occasion: "Urodziny"),
                       GiftItem(text: "Szal w kwiaty", status: .given, price: 89, occasion: "Dzień Matki")]
        e5.cardStyle = .holo
        mama.ext = e5

        return [kasia, ola, michal, zuzia, bartek, mama]
    }
}
