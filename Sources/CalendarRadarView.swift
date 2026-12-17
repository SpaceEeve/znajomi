import SwiftUI

struct CalendarRadarView: View {
    @EnvironmentObject var store: Store
    @State private var mode = 0
    @State private var horizon = 30
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var month = Calendar.current.component(.month, from: Date())

    private static let monthNames = ["Styczeń", "Luty", "Marzec", "Kwiecień", "Maj", "Czerwiec", "Lipiec", "Sierpień", "Wrzesień", "Październik", "Listopad", "Grudzień"]

    private var cal: Calendar {
        var c = Calendar.current
        c.firstWeekday = 2
        return c
    }

    // MARK: dane

    private func eventsIn(year: Int) -> [FriendEvent] {
        let c = Calendar.current
        func make(_ m: Int, _ d: Int) -> Date? {
            c.date(from: DateComponents(year: year, month: m, day: d)) ?? c.date(from: DateComponents(year: year, month: m, day: min(d, 28)))
        }
        var out: [FriendEvent] = []
        for f in store.friends where !f.name.isEmpty {
            if f.hasBday {
                let bc = c.dateComponents([.month, .day], from: f.bday)
                if let d = make(bc.month ?? 1, bc.day ?? 1) {
                    out.append(FriendEvent(id: "\(f.id)-b-\(year)", friendID: f.id, name: f.name, kind: .birthday, title: "Urodziny: \(f.name)", body: "", date: d))
                }
            }
            for s in f.ext.specialDates {
                var date: Date?
                if s.yearly {
                    let sc = c.dateComponents([.month, .day], from: s.date)
                    date = make(sc.month ?? 1, sc.day ?? 1)
                } else if c.component(.year, from: s.date) == year {
                    date = s.date
                }
                if let d = date {
                    out.append(FriendEvent(id: "\(f.id)-s-\(s.id)-\(year)", friendID: f.id, name: f.name, kind: .special, title: "\(s.title): \(f.name)", body: "", date: d))
                }
            }
        }
        return out
    }

    // MARK: widok

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        Picker("", selection: $mode) {
                            Text("Radar roku").tag(0)
                            Text("Oś czasu").tag(1)
                        }
                        .pickerStyle(.segmented).padding(.horizontal)
                        if mode == 0 { radar } else { timeline }
                    }
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Kalendarz")
            .friendDestination()
            .globalActions()
        }
    }

    // MARK: radar roku

    private var radar: some View {
        let evs = eventsIn(year: year)
        let byDay = Dictionary(grouping: evs) { e -> Int in
            let c = Calendar.current.dateComponents([.month, .day], from: e.date)
            return (c.month ?? 0) * 100 + (c.day ?? 0)
        }
        return VStack(spacing: 14) {
            HStack {
                Button { Haptics.tap(); year -= 1 } label: { Image(systemName: "chevron.left.circle.fill").font(.title2) }
                Spacer()
                Text(String(year)).font(.rounded(26, .heavy))
                Spacer()
                Button { Haptics.tap(); year += 1 } label: { Image(systemName: "chevron.right.circle.fill").font(.title2) }
            }.padding(.horizontal, 24)

            monthList(evs)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(1...12, id: \.self) { m in monthCard(m, byDay) }
            }.padding(.horizontal)
        }
    }

    private func monthList(_ evs: [FriendEvent]) -> some View {
        let list = evs.filter { Calendar.current.component(.month, from: $0.date) == month }.sorted { $0.date < $1.date }
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "\(CalendarRadarView.monthNames[month - 1]) \(String(year))")
            if list.isEmpty {
                VStack(spacing: 4) {
                    EmptyStateIllustration(kind: .timeline, size: 110)
                    Text("Brak wydarzeń w tym miesiącu").font(.rounded(13, .medium)).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity)
            } else {
                ForEach(list) { e in eventRow(e, showDate: true) }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel().padding(.horizontal)
    }

    private func monthCard(_ m: Int, _ byDay: [Int: [FriendEvent]]) -> some View {
        let c = cal
        let first = c.date(from: DateComponents(year: year, month: m, day: 1)) ?? Date()
        let days = c.range(of: .day, in: .month, for: first)?.count ?? 30
        let offset = (c.component(.weekday, from: first) - c.firstWeekday + 7) % 7
        let cells: [Int?] = Array(repeating: nil, count: offset) + (1...days).map { Optional($0) }
        let now = Date()
        let isThisMonth = c.component(.year, from: now) == year && c.component(.month, from: now) == m
        let today = c.component(.day, from: now)
        let selected = m == month
        let count = byDay.filter { $0.key / 100 == m }.values.reduce(0) { $0 + $1.count }

        return Button { Haptics.select(); withAnimation(.spring(response: 0.3)) { month = m } } label: {
            VStack(spacing: 4) {
                HStack {
                    Text(CalendarRadarView.monthNames[m - 1]).font(.rounded(13, .heavy))
                    Spacer()
                    if count > 0 { Text("\(count)").font(.rounded(11, .heavy)).padding(.horizontal, 6).padding(.vertical, 1).background(Color.accentColor.opacity(0.25), in: Capsule()) }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 7), spacing: 1) {
                    ForEach(0..<cells.count, id: \.self) { i in
                        if let d = cells[i] {
                            dayCell(d, events: byDay[m * 100 + d] ?? [], isToday: isThisMonth && d == today)
                        } else {
                            Color.clear.frame(height: 22)
                        }
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.ultraThinMaterial))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(selected ? Color.accentColor : Color.white.opacity(0.3), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }

    private func dayCell(_ d: Int, events: [FriendEvent], isToday: Bool) -> some View {
        VStack(spacing: 1) {
            Text("\(d)").font(.system(size: 8, weight: isToday ? .heavy : .regular, design: .rounded))
                .foregroundStyle(isToday ? Color.white : Color.primary)
                .frame(width: 13, height: 13)
                .background(isToday ? Color.accentColor : Color.clear, in: Circle())
            HStack(spacing: 1) {
                ForEach(Array(events.prefix(3).enumerated()), id: \.offset) { _, e in
                    Circle().fill(store.friend(e.friendID)?.accentColor ?? .pink).frame(width: 4, height: 4)
                }
            }.frame(height: 5)
        }
        .frame(height: 22)
    }

    // MARK: oś czasu

    private var timeline: some View {
        let evs = store.friends.flatMap { $0.events(horizonDays: horizon) }.sorted { $0.date < $1.date }
        let groups = Dictionary(grouping: evs) { Calendar.current.startOfDay(for: $0.date) }.sorted { $0.key < $1.key }
        return VStack(spacing: 12) {
            Picker("", selection: $horizon) {
                Text("30 dni").tag(30)
                Text("90 dni").tag(90)
            }
            .pickerStyle(.segmented).padding(.horizontal, 60)
            if groups.isEmpty {
                VStack(spacing: 8) {
                    EmptyStateIllustration(kind: .timeline)
                    Text("Nic nie zaplanowane w tym czasie").foregroundStyle(.secondary).font(.rounded(15, .medium))
                }.padding(.top, 20)
            } else {
                ForEach(groups, id: \.key) { day, items in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(dayLabel(day)).font(.rounded(14, .heavy)).foregroundStyle(.secondary)
                        ForEach(items) { e in eventRow(e, showDate: false) }
                    }
                    .padding(.horizontal).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func dayLabel(_ d: Date) -> String {
        let n = daysFromToday(d)
        if n == 0 { return "Dziś" }
        if n == 1 { return "Jutro" }
        return d.formatted(.dateTime.weekday(.wide).day().month(.wide)) + " · za \(n) dni"
    }

    private func eventRow(_ e: FriendEvent, showDate: Bool) -> some View {
        let f = store.friend(e.friendID)
        let n = daysFromToday(e.date)
        return NavigationLink(value: e.friendID) {
            HStack(spacing: 10) {
                if let f = f { Avatar(f: f, size: 40, animated: false) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(e.kind.emoji + " " + e.title).font(.rounded(14, .bold)).multilineTextAlignment(.leading)
                    if showDate {
                        Text(e.date.formatted(.dateTime.day().month(.wide)) + (n == 0 ? " · dziś" : (n > 0 ? " · za \(n) dni" : " · minęło")))
                            .font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    } else if e.kind == .giftReminder || e.kind == .contact {
                        Text(e.body).font(.rounded(11, .medium)).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(10)
            .glassCard(accent: f?.accentColor ?? .pink, style: .classic, radius: 16)
        }
        .buttonStyle(.plain)
    }
}
