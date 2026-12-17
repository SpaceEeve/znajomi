import SwiftUI

struct StoreNotice: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

final class Store: ObservableObject {
    @Published var friends: [Friend] = [] { didSet { scheduleSave() } }
    @Published var notice: StoreNotice?

    private let url: URL
    private let io = DispatchQueue(label: "pl.moje.znajomi.io", qos: .utility)
    private var pending: DispatchWorkItem?
    private var suppressSave = false

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        url = docs.appendingPathComponent("friends.json")
        load()
    }

    // MARK: - Wczytywanie i migracje

    private func load() {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let data = try Data(contentsOf: url)
            var list = try JSONDecoder().decode([Friend].self, from: data)
            var migrated = false
            for i in list.indices {
                if let p = list[i].photo {                       // zdjęcie z formatu v1 -> osobny plik
                    PhotoStore.write(p, id: list[i].id)
                    list[i].photo = nil
                    var e = list[i].ext
                    e.hasPhoto = true
                    list[i].ext = e
                    migrated = true
                }
                if list[i].migrateLegacy() { migrated = true }   // tekst `gifts` -> lista prezentów
            }
            suppressSave = true
            friends = list
            suppressSave = false
            if migrated { scheduleSave() }
        } catch {
            preserveCorruptedFile(error)
        }
    }

    /// Uszkodzonego pliku nigdy nie nadpisujemy po cichu - zachowujemy kopię z datą.
    private func preserveCorruptedFile(_ error: Error) {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        let copy = url.deletingLastPathComponent().appendingPathComponent("friends.corrupt-\(f.string(from: Date())).json")
        var saved = false
        do { try FileManager.default.copyItem(at: url, to: copy); saved = true } catch {}
        notice = StoreNotice(
            title: "Nie udało się wczytać danych",
            message: saved
                ? "Plik z danymi jest uszkodzony. Zachowałam jego kopię (\(copy.lastPathComponent)) w folderze aplikacji w Plikach. Możesz też zaimportować swoją kopię zapasową w Ustawieniach."
                : "Plik z danymi jest uszkodzony i nie udało się zrobić jego kopii. Nie zapisuj nowych danych, zanim nie zaimportujesz kopii zapasowej.")
    }

    // MARK: - Zapis (atomowy, z debounce)

    private func scheduleSave() {
        guard !suppressSave else { return }
        pending?.cancel()
        let snapshot = friends
        let item = DispatchWorkItem { [weak self] in self?.write(snapshot) }
        pending = item
        io.asyncAfter(deadline: .now() + 0.5, execute: item)
    }

    private func write(_ snapshot: [Friend]) {
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.notice = StoreNotice(title: "Nie udało się zapisać", message: "Sprawdź, czy w telefonie jest wolne miejsce, i spróbuj ponownie.")
            }
            return
        }
        DispatchQueue.main.async { Notifier.reschedule(snapshot) }
    }

    /// Natychmiastowy zapis (np. gdy aplikacja idzie w tło).
    func flush() {
        pending?.cancel()
        pending = nil
        let snapshot = friends
        io.sync { self.write(snapshot) }
    }

    // MARK: - Operacje

    func friend(_ id: UUID) -> Friend? { friends.first { $0.id == id } }

    var groups: [String] {
        Array(Set(friends.map { $0.ext.group }.filter { !$0.isEmpty })).sorted()
    }

    private func normalized(_ f: Friend, touch: Bool) -> Friend {
        var g = f
        if let p = g.photo {
            PhotoStore.write(p, id: g.id)
            var e = g.ext
            e.hasPhoto = true
            g.ext = e
            g.photo = nil
        } else if !g.ext.hasPhoto {
            PhotoStore.delete(g.id)
        }
        if touch { g.updatedAt = Date() }
        return g
    }

    func upsert(_ f: Friend, touch: Bool = true) {
        let g = normalized(f, touch: touch)
        if let i = friends.firstIndex(where: { $0.id == g.id }) { friends[i] = g } else { friends.append(g) }
    }

    /// Scala wiele osób naraz (import) - jeden zapis zamiast wielu.
    func merge(_ list: [Friend]) {
        var all = friends
        for f in list {
            let g = normalized(f, touch: false)
            if let i = all.firstIndex(where: { $0.id == g.id }) { all[i] = g } else { all.append(g) }
        }
        friends = all
    }

    func delete(_ f: Friend) {
        PhotoStore.delete(f.id)
        friends = friends.filter { $0.id != f.id }.map { other in
            var g = other
            if g.ext.relations.contains(where: { $0.otherID == f.id }) {
                var e = g.ext
                e.relations.removeAll { $0.otherID == f.id }
                g.ext = e
            }
            return g
        }
    }

    // MARK: - Dane przykładowe

    var hasSamples: Bool { friends.contains { $0.ext.isSample } }

    func addSamples() { merge(SampleData.make()) }

    func removeSamples() {
        let ids = Set(friends.filter { $0.ext.isSample }.map { $0.id })
        ids.forEach { PhotoStore.delete($0) }
        friends = friends.filter { !ids.contains($0.id) }.map { other in
            var g = other
            var e = g.ext
            e.relations.removeAll { ids.contains($0.otherID) }
            g.ext = e
            return g
        }
    }

    // MARK: - Rozmiary danych

    func dataFileSize() -> Int {
        (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
    }
}
