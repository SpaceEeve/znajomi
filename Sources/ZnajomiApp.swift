import SwiftUI
import LocalAuthentication

@main
struct ZnajomiApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { RootView().environmentObject(store) }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @AppStorage("theme") private var themeRaw = AppTheme.roseQuartz.rawValue
    @AppStorage("lock") private var lock = false
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var showSplash = UserDefaults.standard.object(forKey: "splash") as? Bool ?? true

    var body: some View {
        let theme = AppTheme.from(themeRaw)
        ZStack {
            TabView {
                FriendsListView().tabItem { Label("Znajomi", systemImage: "heart.fill") }
                CalendarRadarView().tabItem { Label("Kalendarz", systemImage: "calendar") }
                HubView().tabItem { Label("Centrum", systemImage: "gift.fill") }
                DiscoverView().tabItem { Label("Odkrywaj", systemImage: "sparkles") }
            }
            if lock && !unlocked {
                LockView(tint: theme.tint) { withAnimation(.easeOut(duration: 0.3)) { unlocked = true } }
                    .transition(.opacity)
            } else if lock && phase != .active {
                PrivacyCover()
            }
            if showSplash { SplashView().transition(.opacity).zIndex(10) }
        }
        .preferredColorScheme(theme.forcedScheme)
        .tint(theme.tint)
        .accentColor(theme.tint)
        .alert(item: $store.notice) { n in
            Alert(title: Text(n.title), message: Text(n.message), dismissButton: .default(Text("OK")))
        }
        .onAppear {
            Notifier.ask()
            Notifier.reschedule(store.friends)
        }
        .onChange(of: phase) { p in
            switch p {
            case .active:
                Notifier.reschedule(store.friends)
            case .inactive:
                store.flush()
            case .background:
                store.flush()
                if lock { unlocked = false }
            @unknown default:
                break
            }
        }
        .task {
            if showSplash {
                try? await Task.sleep(nanoseconds: 1_300_000_000)
                withAnimation(.easeInOut(duration: 0.5)) { showSplash = false }
            }
        }
    }
}

// MARK: - Ekran startowy

struct SplashView: View {
    @State private var appear = false
    @State private var rings = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AuroraBackground()
            ForEach(0..<3, id: \.self) { i in
                Circle().stroke(Color(hex: 0xFF6FA5).opacity(0.55), lineWidth: 2)
                    .frame(width: 120, height: 120)
                    .scaleEffect(rings ? 2.6 + CGFloat(i) * 0.5 : 0.6)
                    .opacity(rings ? 0 : 0.9)
                    .animation(reduceMotion ? nil : .easeOut(duration: 1.3).delay(Double(i) * 0.18), value: rings)
            }
            VStack(spacing: 16) {
                AppLogoView(size: 120)
                    .shadow(color: Color(hex: 0xFF6FA5, alpha: 0.5), radius: 24, y: 8)
                    .scaleEffect(appear ? 1 : 0.55)
                    .opacity(appear ? 1 : 0)
                Text("Super znajomi").font(.rounded(30, .heavy))
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 12)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.7)) { appear = true }
            rings = true
        }
    }
}

// MARK: - Blokada

struct LockView: View {
    let tint: Color
    let onOK: () -> Void
    @Environment(\.scenePhase) private var phase
    @State private var lastAttempt = Date.distantPast

    var body: some View {
        ZStack {
            AuroraBackground()
            VStack(spacing: 18) {
                LockIllustration(tint: tint)
                Text("Super znajomi").font(.rounded(28, .heavy))
                Text("Odblokuj, aby zobaczyć swoich znajomych 💕").font(.rounded(14, .medium)).foregroundStyle(.secondary)
                Button("Odblokuj") { auth(force: true) }.buttonStyle(.borderedProminent).controlSize(.large)
            }
        }
        .onAppear { auth(force: false) }
        .onChange(of: phase) { p in if p == .active { auth(force: false) } }
    }

    private func auth(force: Bool) {
        if !force && Date().timeIntervalSince(lastAttempt) < 1.5 { return }
        lastAttempt = Date()
        let c = LAContext()
        var e: NSError?
        guard c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e) else { onOK(); return }
        c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Odblokuj swoich znajomych 💕") { ok, _ in
            DispatchQueue.main.async {
                lastAttempt = Date()
                if ok { onOK() }
            }
        }
    }
}

/// Zasłona w przełączniku aplikacji (bez ponownego pytania o Face ID).
struct PrivacyCover: View {
    var body: some View {
        ZStack {
            AuroraBackground()
            AppLogoView(size: 96)
        }
    }
}
