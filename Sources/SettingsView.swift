import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @AppStorage("theme") private var themeRaw = AppTheme.roseQuartz.rawValue
    @AppStorage("tone") private var tone = "warm"
    @AppStorage("haptics") private var haptics = true
    @AppStorage("confetti") private var confetti = true
    @AppStorage("splash") private var splash = true
    @AppStorage("notif") private var notif = true
    @AppStorage("notifHour") private var hour = 9
    @AppStorage("notifWeek") private var week = true
    @AppStorage("notifContact") private var contact = true
    @AppStorage("lock") private var lock = false

    @State private var exportDoc = DataDocument()
    @State private var exportType: UTType = .json
    @State private var exportName = "znajomi-backup"
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var pending: ImportPreview?
    @State private var message = ""
    @State private var confirmSamplesRemove = false

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                Form {
                    headerSection
                    appearanceSection
                    notificationsSection
                    privacySection
                    dataSection
                    samplesSection
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Ustawienia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { dismiss() } } }
            .fileExporter(isPresented: $showExporter, document: exportDoc, contentType: exportType, defaultFilename: exportName) { result in
                switch result {
                case .success: message = "Zapisano plik ✅"; Haptics.success()
                case .failure: message = "Nie udało się zapisać pliku 🥺"
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
            .alert("Podgląd importu", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button("Importuj") {
                    if let p = pending { store.merge(p.toApply); message = "Zaimportowano \(p.toApply.count) ✅"; Haptics.success() }
                    pending = nil
                }
                Button("Anuluj", role: .cancel) { pending = nil }
            } message: {
                if let p = pending {
                    Text("W pliku: \(p.total). Nowe: \(p.added.count), do zaktualizowania: \(p.updated.count), bez zmian: \(p.unchanged).")
                }
            }
            .confirmationDialog("Usunąć profile przykładowe?", isPresented: $confirmSamplesRemove) {
                Button("Usuń przykładowe", role: .destructive) { store.removeSamples(); Haptics.warning() }
            }
        }
    }

    // MARK: sekcje

    private var headerSection: some View {
        Section {
            HStack(spacing: 14) {
                AppLogoView(size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Super znajomi").font(.rounded(22, .heavy))
                    Text("Wersja \(AppInfo.versionString)").font(.rounded(12, .medium)).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var appearanceSection: some View {
        Section("Wygląd") {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(AppTheme.allCases) { t in themeTile(t) }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            Picker("Ton aplikacji", selection: $tone) {
                Text("Ciepły / cute").tag("warm")
                Text("Neutralny").tag("neutral")
            }
            .pickerStyle(.segmented)
            Toggle("Haptyka 📳", isOn: $haptics)
            Toggle("Konfetti 🎉", isOn: $confetti)
            Toggle("Animowany ekran startowy ✨", isOn: $splash)
        }
    }

    private func themeTile(_ t: AppTheme) -> some View {
        let dark = t.forcedScheme == .dark
        let selected = themeRaw == t.rawValue
        return Button { themeRaw = t.rawValue; Haptics.select() } label: {
            VStack(spacing: 8) {
                HStack(spacing: -8) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle().fill(t.swatch[i]).frame(width: 26, height: 26).overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 1.5))
                    }
                }
                Text("\(t.emoji) \(t.title)").font(.rounded(12, .heavy)).foregroundStyle(dark ? Color.white : Color(hex: 0x4A3340))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: t.base(dark ? .dark : .light), startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(selected ? t.tint : Color.white.opacity(0.4), lineWidth: selected ? 3 : 1))
        }
        .buttonStyle(.plain)
    }

    private var notificationsSection: some View {
        Section("Przypomnienia") {
            Toggle("Powiadomienia 🔔", isOn: $notif)
            Picker("Godzina", selection: $hour) {
                ForEach(6..<23, id: \.self) { Text(String(format: "%02d:00", $0)).tag($0) }
            }
            Toggle("Prezent: 7 dni przed urodzinami 🎁", isOn: $week)
            Toggle("Zaległy kontakt 💬", isOn: $contact)
            Button("Poproś o zgodę na powiadomienia") { Notifier.ask() }
            Text("Telefon pozwala zaplanować maks. 64 powiadomienia. Aplikacja zawsze ustawia 60 najbliższych i odświeża je przy każdym uruchomieniu.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .onChange(of: notif) { _ in Notifier.reschedule(store.friends) }
        .onChange(of: hour) { _ in Notifier.reschedule(store.friends) }
        .onChange(of: week) { _ in Notifier.reschedule(store.friends) }
        .onChange(of: contact) { _ in Notifier.reschedule(store.friends) }
    }

    private var privacySection: some View {
        Section("Prywatność") {
            Toggle("Blokada Face ID / kodem 🔒", isOn: $lock)
            Text("Ekran jest zasłaniany także w przełączniku aplikacji.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var dataSection: some View {
        Section("Dane i kopia zapasowa") {
            Button { exportJSON() } label: { Label("Eksportuj kopię zapasową (JSON)", systemImage: "square.and.arrow.up") }
            Button { exportCSV() } label: { Label("Eksportuj do Excela (CSV)", systemImage: "tablecells") }
            Button { showImporter = true } label: { Label("Importuj z pliku", systemImage: "square.and.arrow.down") }
            if !message.isEmpty { Text(message).font(.caption) }
            LabeledContent("Dane (friends.json)", value: formatBytes(store.dataFileSize()))
            LabeledContent("Zdjęcia", value: formatBytes(PhotoStore.totalBytes()))
            LabeledContent("Osób", value: "\(store.friends.count)")
        }
    }

    private var samplesSection: some View {
        Section("Dane przykładowe") {
            Button("Załaduj 6 przykładowych profili") { store.addSamples(); Haptics.success() }
            if store.hasSamples {
                Button("Usuń profile przykładowe", role: .destructive) { confirmSamplesRemove = true }
            }
            Text("Profile testowe pokażą, jak wyglądają wykresy, kalendarz i konstelacja.").font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: akcje

    private func exportJSON() {
        guard let d = Backup.encode(store.friends) else { message = "Nie udało się przygotować kopii 🥺"; return }
        exportDoc = DataDocument(data: d)
        exportType = .json
        exportName = "znajomi-backup"
        showExporter = true
    }

    private func exportCSV() {
        exportDoc = DataDocument(data: Backup.csv(store.friends))
        exportType = .commaSeparatedText
        exportName = "znajomi"
        showExporter = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let preview = Backup.preview(data: data, existing: store.friends) else {
            message = "Nie udało się odczytać pliku 🥺"
            return
        }
        if preview.toApply.isEmpty { message = "Wszystko już jest aktualne ✅" } else { pending = preview }
    }
}
