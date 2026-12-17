# Znajomi v2 – notatki dla kolejnych części

Kontrakt API (Część 1):
- `Friend.ext` (struktura `Extra`), `Friend.photo` jest tylko przejściowe (edycja). Zdjęcie czytaj przez `PhotoStore.image(f.id)` gdy `f.ext.hasPhoto`.
- Zapis: `store.upsert(friend)`, `store.delete(friend)`, `store.merge([...])`, `store.flush()` (tło), `store.notice` (alert).
- Pole tekstowe `gifts` jest wygaszone (migrowane do `ext.giftList`); używaj `giftList` (status/cena/link/okazja).
- Wydarzenia: `friend.events(horizonDays:)`. Powiadomienia: `Notifier.reschedule(store.friends)`.
- Ustawienia (UserDefaults): theme, tone (warm/neutral), haptics, confetti, splash, notif, notifHour, notifWeek, notifContact, lock, sort.
- Import: `Backup.preview(data:existing:)` -> `store.merge(preview.toApply)`. Eksport: `Backup.encode`, `Backup.csv`, `DataDocument`.

Część 2 (widoki): Illustrations.swift, Components.swift, FriendsListView.swift, DetailView.swift, EditFriendView.swift.
Wymagane w Części 3: `SettingsView()`, `RouletteView(onOpen: (UUID) -> Void)`, `SplashView`/`LockView`/`ZnajomiApp`, RootView z TabView (Znajomi=`FriendsListView()`),
każda zakładka: własny NavigationStack + `.friendDestination()` + `.globalActions()` + `AuroraBackground()`.
Limit ViewBuilder = 10 dzieci -> dziel na Group {}.

Część 3: CalendarRadarView, HubView, DiscoverView (Charts + Konstelacja), RouletteView, SettingsView, ZnajomiApp (RootView, SplashView, LockView, PrivacyCover).
Dodano Extra.knownSince ("Znamy się od") do statystyk najdłuższych znajomości.
