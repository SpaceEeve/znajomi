import SwiftUI
import UserNotifications

enum Theme { static let colors: [Color] = [.pink, .purple, .blue, .mint, .orange, .teal, .red, .indigo] }

struct CustomField: Codable, Identifiable, Hashable { var id = UUID(); var key = ""; var value = "" }
struct GiftItem: Codable, Identifiable, Hashable { var id = UUID(); var text = ""; var done = false }
struct Memory: Codable, Identifiable, Hashable { var id = UUID(); var date = Date(); var text = "" }

/// Nowsze pola trzymane osobno, żeby stare zapisy nadal się wczytywały.
struct Extra: Codable, Hashable {
    var group = ""
    var favorite = false
    var closeness = 3
    var accent = 0
    var lastContact: Date? = nil
    var giftList: [GiftItem] = []
    var memories: [Memory] = []
}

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
    var gifts = ""
    var notes = ""
    var emoji = ["🌸", "🐱", "🦊", "🐻", "🍓", "🌷", "🐰", "🦋"].randomElement()!
    var photo: Data? = nil
    var custom: [CustomField] = []
    var x: Extra? = nil
    var ext: Extra { get { x ?? Extra() } set { x = newValue } }

    var accentColor: Color { Theme.colors[ext.accent % Theme.colors.count] }

    var daysToBirthday: Int? {
        guard hasBday else { return nil }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var c = cal.dateComponents([.month, .day], from: bday)
        c.year = cal.component(.year, from: today)
        guard var next = cal.date(from: c) else { return nil }
        if next < today {
            c.year = (c.year ?? 0) + 1
            next = cal.date(from: c) ?? next
        }
        return cal.dateComponents([.day], from: today, to: next).day
    }
    var age: Int? {
        guard hasBday, let a = Calendar.current.dateComponents([.year], from: bday, to: Date()).year, a > 0 else { return nil }
        return a
    }
    var daysSinceContact: Int? {
        guard let d = ext.lastContact else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: d), to: cal.startOfDay(for: Date())).day
    }
    var zodiac: String? {
        guard hasBday else { return nil }
        let c = Calendar.current.dateComponents([.month, .day], from: bday)
        let m = c.month ?? 1, d = c.day ?? 1
        let t: [(Int, Int, String)] = [(1, 20, "♑ Koziorożec"), (2, 19, "♒ Wodnik"), (3, 21, "♓ Ryby"), (4, 20, "♈ Baran"),
            (5, 21, "♉ Byk"), (6, 21, "♊ Bliźnięta"), (7, 23, "♋ Rak"), (8, 23, "♌ Lew"), (9, 23, "♍ Panna"),
            (10, 23, "♎ Waga"), (11, 22, "♏ Skorpion"), (12, 22, "♐ Strzelec")]
        for (mm, dd, n) in t where m < mm || (m == mm && d < dd) { return n }
        return "♑ Koziorożec"
    }
}

enum SortMode: String, CaseIterable {
    case name = "Imię A–Z", bday = "Najbliższe urodziny", contact = "Dawno nie gadałyśmy", close = "Najbliżsi"
}

enum Notifier {
    static func ask() { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in } }
    static func reschedule(_ friends: [Friend]) {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        guard UserDefaults.standard.object(forKey: "notif") as? Bool ?? true else { return }
        for f in friends where f.hasBday && !f.name.isEmpty {
            add(c, f.id.uuidString + "-0", "🎉 Dziś urodziny: \(f.name)!", "Złóż życzenia 💕", f.bday)
            let eve = Calendar.current.date(byAdding: .day, value: -1, to: f.bday) ?? f.bday
            add(c, f.id.uuidString + "-1", "🎂 Jutro urodziny: \(f.name)", "Pomyśl o prezencie 🎁", eve)
        }
    }
    private static func add(_ c: UNUserNotificationCenter, _ id: String, _ title: String, _ body: String, _ date: Date) {
        var dc = Calendar.current.dateComponents([.month, .day], from: date)
        dc.hour = 9
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body; content.sound = .default
        c.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))
    }
}

final class Store: ObservableObject {
    @Published var friends: [Friend] = [] { didSet { save() } }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("friends.json")

    init() {
        if let d = try? Data(contentsOf: url), let f = try? JSONDecoder().decode([Friend].self, from: d) { friends = f }
    }
    func save() {
        if let d = try? JSONEncoder().encode(friends) { try? d.write(to: url, options: .atomic) }
        Notifier.reschedule(friends)
    }
    func upsert(_ f: Friend) {
        if let i = friends.firstIndex(where: { $0.id == f.id }) { friends[i] = f } else { friends.append(f) }
    }
    func delete(_ f: Friend) { friends.removeAll { $0.id == f.id } }
    var groups: [String] { Array(Set(friends.map { $0.ext.group }.filter { !$0.isEmpty })).sorted() }

    func exportURL() -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("znajomi-backup.json")
        if let d = try? JSONEncoder().encode(friends) { try? d.write(to: u) }
        return u
    }
    func importData(_ d: Data) -> Int {
        guard let list = try? JSONDecoder().decode([Friend].self, from: d) else { return 0 }
        var all = friends
        for f in list {
            if let i = all.firstIndex(where: { $0.id == f.id }) { all[i] = f } else { all.append(f) }
        }
        friends = all
        return list.count
    }
}

extension UIImage {
    func squareJPEG(_ side: CGFloat = 400) -> Data? {
        let m = min(size.width, size.height)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let r = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: fmt)
        let s = side / m
        return r.jpegData(withCompressionQuality: 0.8) { _ in
            draw(in: CGRect(x: -(size.width - m) / 2 * s, y: -(size.height - m) / 2 * s, width: size.width * s, height: size.height * s))
        }
    }
}
