import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// Kolory przypisywane pojedynczym osobom (pole `accent`).
enum Palette {
    static let accents: [Color] = [
        Color(hex: 0xFF6FA5), Color(hex: 0xA678F0), Color(hex: 0x4F9DFF), Color(hex: 0x3DDBB0),
        Color(hex: 0xFF9A4D), Color(hex: 0x27B5C9), Color(hex: 0xFF5C6C), Color(hex: 0x6C6CF0)
    ]
    static func accent(_ i: Int) -> Color { accents[((i % accents.count) + accents.count) % accents.count] }
}

/// Motywy całej aplikacji (wybierane w Ustawieniach, klucz "theme" w UserDefaults).
enum AppTheme: String, CaseIterable, Identifiable {
    case roseQuartz, midnightVelvet, lavenderDream, matchaLatte, peachSunset, cyberNeon

    var id: String { rawValue }

    static func from(_ raw: String) -> AppTheme { AppTheme(rawValue: raw) ?? .roseQuartz }

    var title: String {
        switch self {
        case .roseQuartz: return "Rose Quartz"
        case .midnightVelvet: return "Midnight Velvet"
        case .lavenderDream: return "Lavender Dream"
        case .matchaLatte: return "Matcha Latte"
        case .peachSunset: return "Peach Sunset"
        case .cyberNeon: return "Cyber Neon"
        }
    }

    var emoji: String {
        switch self {
        case .roseQuartz: return "🌸"
        case .midnightVelvet: return "🌌"
        case .lavenderDream: return "🔮"
        case .matchaLatte: return "🍵"
        case .peachSunset: return "🍑"
        case .cyberNeon: return "🪩"
        }
    }

    /// Motywy ciemne wymuszają tryb ciemny niezależnie od systemu.
    var forcedScheme: ColorScheme? {
        switch self {
        case .midnightVelvet, .cyberNeon: return .dark
        default: return nil
        }
    }

    func resolved(_ system: ColorScheme) -> ColorScheme { forcedScheme ?? system }

    var tint: Color {
        switch self {
        case .roseQuartz: return Color(hex: 0xFF6FA5)
        case .midnightVelvet: return Color(hex: 0xB69CFF)
        case .lavenderDream: return Color(hex: 0x9B7BFF)
        case .matchaLatte: return Color(hex: 0x5FB985)
        case .peachSunset: return Color(hex: 0xFF8A5B)
        case .cyberNeon: return Color(hex: 0x19F0D0)
        }
    }

    /// Dwa kolory bazowego gradientu tła (góra → dół).
    func base(_ system: ColorScheme) -> [Color] {
        let dark = resolved(system) == .dark
        switch self {
        case .roseQuartz: return dark ? [Color(hex: 0x2A1F26), Color(hex: 0x1E1520)] : [Color(hex: 0xFFF3F7), Color(hex: 0xFFE3EE)]
        case .midnightVelvet: return [Color(hex: 0x120B24), Color(hex: 0x241044)]
        case .lavenderDream: return dark ? [Color(hex: 0x1D1830), Color(hex: 0x2B2150)] : [Color(hex: 0xF5F0FF), Color(hex: 0xE8DEFF)]
        case .matchaLatte: return dark ? [Color(hex: 0x16201A), Color(hex: 0x203227)] : [Color(hex: 0xF2F8EF), Color(hex: 0xE0EFD9)]
        case .peachSunset: return dark ? [Color(hex: 0x2A1C17), Color(hex: 0x3A2219)] : [Color(hex: 0xFFF5EC), Color(hex: 0xFFE2CE)]
        case .cyberNeon: return [Color(hex: 0x07070F), Color(hex: 0x0E0A24)]
        }
    }

    /// Cztery kolory rozmytych kół aurory.
    func blobs(_ system: ColorScheme) -> [Color] {
        let dark = resolved(system) == .dark
        switch self {
        case .roseQuartz:
            return dark ? [Color(hex: 0xB8467A), Color(hex: 0x7A4BB5), Color(hex: 0xD36B8E), Color(hex: 0x5B3A7A)]
                        : [Color(hex: 0xFF9EC0), Color(hex: 0xFFC7A8), Color(hex: 0xD9B8FF), Color(hex: 0xFFD6E8)]
        case .midnightVelvet:
            return [Color(hex: 0x5B2C9E), Color(hex: 0x2D3FA8), Color(hex: 0xA2308C), Color(hex: 0x3B1E6E)]
        case .lavenderDream:
            return dark ? [Color(hex: 0x6A4FD1), Color(hex: 0x9B4FA8), Color(hex: 0x3C5BB0), Color(hex: 0x58419E)]
                        : [Color(hex: 0xC5B0FF), Color(hex: 0xFFC2E2), Color(hex: 0xB5D4FF), Color(hex: 0xE3D3FF)]
        case .matchaLatte:
            return dark ? [Color(hex: 0x3C7A55), Color(hex: 0x2E6B63), Color(hex: 0x6A8A3A), Color(hex: 0x2F5E49)]
                        : [Color(hex: 0xB6E2A1), Color(hex: 0xF3E7C1), Color(hex: 0x9FD8C4), Color(hex: 0xD6EDB9)]
        case .peachSunset:
            return dark ? [Color(hex: 0xB8582F), Color(hex: 0xA83F5B), Color(hex: 0xB8842F), Color(hex: 0x8A4A2F)]
                        : [Color(hex: 0xFFB48A), Color(hex: 0xFF9EB1), Color(hex: 0xFFD59A), Color(hex: 0xFFC4A3)]
        case .cyberNeon:
            return [Color(hex: 0x00E5FF), Color(hex: 0xFF2BD6), Color(hex: 0x7A2BFF), Color(hex: 0x00FFA3)]
        }
    }

    /// Kropki podglądu motywu w Ustawieniach.
    var swatch: [Color] { Array(blobs(.light).prefix(3)) }
}
