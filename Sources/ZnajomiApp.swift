import SwiftUI
import LocalAuthentication

struct LockView: View {
    let onOK: () -> Void
    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("🔒").font(.system(size: 60))
                Text("Super znajomi").font(.title.bold())
                Button("Odblokuj") { auth() }.buttonStyle(.borderedProminent)
            }
        }.onAppear { auth() }
    }
    func auth() {
        let c = LAContext()
        var e: NSError?
        if c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e) {
            c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Odblokuj swoich znajomych 💕") { ok, _ in
                if ok { DispatchQueue.main.async { onOK() } }
            }
        } else { onOK() }
    }
}

@main
struct ZnajomiApp: App {
    @StateObject private var store = Store()
    @AppStorage("lock") private var lock = false
    @State private var unlocked = false
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView().environmentObject(store).tint(.pink)
                if lock && !unlocked { LockView { unlocked = true } }
            }
            .onAppear { Notifier.ask(); Notifier.reschedule(store.friends) }
            .onChange(of: phase) { p in if p == .background { unlocked = false } }
        }
    }
}
