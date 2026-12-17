import SwiftUI

struct PickedFriend: Identifiable { let id: UUID }

struct HubView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0
    @State private var showGiven = false
    @State private var showReturned = false
    @State private var quickGift: PickedFriend?
    @State private var quickLoan: PickedFriend?
    @State private var celebrate = false

    // MARK: dane

    private var giftGroups: [(friend: Friend, gifts: [GiftItem])] {
        store.friends.compactMap { f -> (friend: Friend, gifts: [GiftItem])? in
            let g = f.ext.giftList.filter { showGiven || $0.status != .given }
            return g.isEmpty ? nil : (friend: f, gifts: g)
        }
        .sorted { ($0.friend.daysToBirthday ?? 999) < ($1.friend.daysToBirthday ?? 999) }
    }

    private var allGifts: [GiftItem] { store.friends.flatMap { $0.ext.giftList } }

    private func loans(_ dir: LoanDirection, returned: Bool) -> [(friend: Friend, loan: Loan)] {
        store.friends.flatMap { f in f.ext.loans.filter { $0.direction == dir && $0.returned == returned }.map { (friend: f, loan: $0) } }
            .sorted { ($0.loan.due ?? .distantFuture) < ($1.loan.due ?? .distantFuture) }
    }

    private func sum(_ items: [(friend: Friend, loan: Loan)]) -> Double { items.compactMap { $0.loan.amount }.reduce(0, +) }

    // MARK: widok

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        Picker("", selection: $tab) {
                            Text("🎁 Prezenty").tag(0)
                            Text("🤝 Pożyczki").tag(1)
                        }
                        .pickerStyle(.segmented).padding(.horizontal)
                        if tab == 0 { gifts } else { loansView }
                    }
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .confetti($celebrate)
            .navigationTitle("Centrum")
            .friendDestination()
            .globalActions()
            .sheet(item: $quickGift) { QuickAddSheet(kind: .gift, friendID: $0.id) }
            .sheet(item: $quickLoan) { QuickAddSheet(kind: .loan, friendID: $0.id) }
        }
    }

    private func addMenu(_ title: String, _ pick: @escaping (PickedFriend) -> Void) -> some View {
        Menu {
            ForEach(store.friends.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }) { f in
                Button(f.name) { pick(PickedFriend(id: f.id)) }
            }
        } label: {
            Label(title, systemImage: "plus.circle.fill").font(.rounded(15, .bold))
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .disabled(store.friends.isEmpty)
        .padding(.horizontal)
    }

    // MARK: prezenty

    private var gifts: some View {
        let toSpend = allGifts.filter { $0.status != .given }.compactMap { $0.price }.reduce(0, +)
        return VStack(spacing: 12) {
            HStack(spacing: 10) {
                statTile("💡", "\(allGifts.filter { $0.status == .idea }.count)", "pomysłów")
                statTile("🛍️", "\(allGifts.filter { $0.status == .bought }.count)", "kupionych")
                statTile("💰", money(toSpend), "do wydania")
            }.padding(.horizontal)
            addMenu("Dodaj prezent") { quickGift = $0 }
            Toggle("Pokaż podarowane", isOn: $showGiven).padding(.horizontal, 24).font(.rounded(14, .semibold))
            if giftGroups.isEmpty {
                VStack(spacing: 8) {
                    EmptyStateIllustration(kind: .gifts)
                    Text("Brak prezentów do kupienia").foregroundStyle(.secondary).font(.rounded(15, .medium))
                }.padding(.top, 16)
            } else {
                ForEach(giftGroups, id: \.friend.id) { group in giftCard(group.friend, group.gifts) }
            }
        }
    }

    private func statTile(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(icon)
            Text(value).font(.rounded(17, .heavy)).minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(.rounded(11, .medium)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10).panel()
    }

    private func giftCard(_ f: Friend, _ list: [GiftItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink(value: f.id) {
                HStack(spacing: 10) {
                    Avatar(f: f, size: 40, animated: false)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(f.name).font(.rounded(16, .heavy))
                        if let d = f.daysToBirthday {
                            Text(d == 0 ? "🎂 dziś urodziny!" : "🎂 urodziny za \(d) dni").font(.rounded(11, .semibold)).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                }
            }.buttonStyle(.plain)
            ForEach(list) { g in
                HStack(alignment: .top, spacing: 10) {
                    Button { cycle(f.id, g.id) } label: { Text(g.status.emoji).font(.system(size: 22)) }.buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(g.text).strikethrough(g.status == .given)
                        Text([g.status.title, g.occasion, g.price.map { money($0) } ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !g.link.isEmpty, let u = URL(string: g.link) { Link(destination: u) { Image(systemName: "link") } }
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(accent: f.accentColor, style: f.ext.cardStyle, radius: 20)
        .padding(.horizontal)
    }

    private func cycle(_ friendID: UUID, _ giftID: UUID) {
        guard var f = store.friend(friendID) else { return }
        var e = f.ext
        guard let i = e.giftList.firstIndex(where: { $0.id == giftID }) else { return }
        let cur = e.giftList[i].status
        let next: GiftStatus = cur == .idea ? .bought : (cur == .bought ? .given : .idea)
        e.giftList[i].status = next
        e.giftList[i].done = next != .idea
        f.ext = e
        store.upsert(f)
        if next == .given { Haptics.success(); celebrate = true } else { Haptics.select() }
    }

    // MARK: pożyczki

    private var loansView: some View {
        let lent = loans(.lent, returned: false)
        let borrowed = loans(.borrowed, returned: false)
        let done = loans(.lent, returned: true) + loans(.borrowed, returned: true)
        return VStack(spacing: 12) {
            HStack(spacing: 10) {
                statTile("➡️", money(sum(lent)), "ktoś jest mi winien")
                statTile("⬅️", money(sum(borrowed)), "ja jestem winna")
            }.padding(.horizontal)
            addMenu("Dodaj pożyczkę") { quickLoan = $0 }
            if lent.isEmpty && borrowed.isEmpty {
                VStack(spacing: 8) {
                    EmptyStateIllustration(kind: .loans)
                    Text("Brak aktywnych pożyczek").foregroundStyle(.secondary).font(.rounded(15, .medium))
                }.padding(.top, 16)
            }
            loanSection("Ja pożyczyłam", lent)
            loanSection("Mnie pożyczono", borrowed)
            if !done.isEmpty {
                Toggle("Pokaż oddane (\(done.count))", isOn: $showReturned).padding(.horizontal, 24).font(.rounded(14, .semibold))
                if showReturned { loanSection("Oddane", done) }
            }
        }
    }

    @ViewBuilder private func loanSection(_ title: String, _ items: [(friend: Friend, loan: Loan)]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(text: title)
                ForEach(items, id: \.loan.id) { it in
                    HStack(spacing: 10) {
                        Avatar(f: it.friend, size: 38, animated: false)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(it.loan.item)\(it.loan.amount.map { " (\(money($0)))" } ?? "")").strikethrough(it.loan.returned)
                            Text(it.friend.name + (it.loan.due.map { " · termin " + $0.formatted(date: .abbreviated, time: .omitted) } ?? ""))
                                .font(.rounded(11, .medium))
                                .foregroundStyle(overdue(it.loan) ? Color.red : Color.secondary)
                        }
                        Spacer()
                        if !it.loan.returned {
                            Button("Oddane ✔") { markReturned(it.friend.id, it.loan.id) }.font(.rounded(12, .bold)).buttonStyle(.bordered)
                        }
                    }
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel().padding(.horizontal)
        }
    }

    private func overdue(_ l: Loan) -> Bool {
        guard !l.returned, let d = l.due else { return false }
        return daysFromToday(d) < 0
    }

    private func markReturned(_ friendID: UUID, _ loanID: UUID) {
        guard var f = store.friend(friendID) else { return }
        var e = f.ext
        if let i = e.loans.firstIndex(where: { $0.id == loanID }) { e.loans[i].returned = true }
        f.ext = e
        store.upsert(f)
        Haptics.success()
        celebrate = true
    }
}
