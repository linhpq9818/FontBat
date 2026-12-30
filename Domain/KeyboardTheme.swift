import Foundation

struct RGB: Codable, Hashable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    init(_ hex: Int) {
        red = Double(hex >> 16 & 255) / 255
        green = Double(hex >> 8 & 255) / 255
        blue = Double(hex & 255) / 255
    }

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

enum CybersigilCollection: String, CaseIterable, Codable, Identifiable, Sendable {
    case liquidChrome = "Liquid Chrome"
    case obsidian = "Obsidian"
    case ghost = "Ghost"
    case bloodChrome = "Blood Chrome"
    case iridescent = "Iridescent"
    case biomechanical = "Biomechanical"
    case abyss = "Abyss"
    case corruptedMetal = "Corrupted Metal"

    var id: Self { self }
}

struct KeyboardTheme: Codable, Identifiable, Hashable, Sendable {
    enum Category: String, Codable, CaseIterable {
        case cybersigilism = "Cybersigilism"
        case light = "Light"
        case dark = "Dark"
        case color = "Color"
        case custom = "My themes"
    }
    enum Face: String, Codable, CaseIterable {
        case system = "System"
        case rounded = "Rounded"
        case serif = "Serif"
        case mono = "Monospaced"
    }
    var id: String
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    var name: String?
    var category: Category
    var background: RGB
    var gradientEnd: RGB?
    var image: Data?
    var key: RGB
    var keyOpacity: Double = 1
    var text: RGB
    var special: RGB
    var specialText: RGB
    var radius: Double = 8
    var border: Double = 0
    var face: Face = .system
    var darkAppearance = false

    private enum CodingKeys: String, CodingKey {
        case id, name, category, background, gradientEnd, image, key, keyOpacity, text, special, specialText
        case radius, border, face, darkAppearance
    }

    // 40 new Cybersigilism presets (5 per signature collection)
    static let cybersigilism: [Self] = [
        // Liquid Chrome (5)
        .init(
            id: "lc-liquid-silver", name: "Liquid Silver", category: .cybersigilism,
            background: RGB(0x1B1C20), gradientEnd: RGB(0x3B3E46),
            key: RGB(0xD8DBE2), keyOpacity: 0.94, text: RGB(0x0D0D10),
            special: RGB(0x7E828E), specialText: RGB(0xFAFAFA),
            radius: 10, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "lc-mercury-wave", name: "Mercury Wave", category: .cybersigilism,
            background: RGB(0x2A2D33), gradientEnd: RGB(0x6D727D),
            key: RGB(0xEEF0F4), keyOpacity: 0.90, text: RGB(0x141519),
            special: RGB(0x454952), specialText: RGB(0xF4F5F7),
            radius: 14, border: 1.0, face: .rounded, darkAppearance: true),
        .init(
            id: "lc-polished-chrome", name: "Polished Chrome", category: .cybersigilism,
            background: RGB(0x0F1013), gradientEnd: RGB(0x262830),
            key: RGB(0x2F323B), keyOpacity: 0.96, text: RGB(0xF2F3F6),
            special: RGB(0xC4C7D0), specialText: RGB(0x0A0A0D),
            radius: 6, border: 1.0, face: .serif, darkAppearance: true),
        .init(
            id: "lc-chrome-grid", name: "Chrome Grid", category: .cybersigilism,
            background: RGB(0x141518), gradientEnd: RGB(0x2E3036),
            key: RGB(0x1F2127), keyOpacity: 1.0, text: RGB(0xE8EAF0),
            special: RGB(0x3B3F4A), specialText: RGB(0xFAFAFA),
            radius: 3, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "lc-mirror-edge", name: "Mirror Edge", category: .cybersigilism,
            background: RGB(0x3A3D45), gradientEnd: RGB(0x121316),
            key: RGB(0xCACED6), keyOpacity: 0.88, text: RGB(0x0B0B0E),
            special: RGB(0x23252C), specialText: RGB(0xE5E7EC),
            radius: 8, border: 0.5, face: .system, darkAppearance: true),

        // Obsidian (5)
        .init(
            id: "ob-obsidian-core", name: "Obsidian Core", category: .cybersigilism,
            background: RGB(0x070709), gradientEnd: RGB(0x16161B),
            key: RGB(0x1A1A20), keyOpacity: 1.0, text: RGB(0xE8E8EC),
            special: RGB(0x2A2A33), specialText: RGB(0xFAFAFA),
            radius: 6, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "ob-black-chrome", name: "Black Chrome", category: .cybersigilism,
            background: RGB(0x0B0B0D), gradientEnd: RGB(0x222328),
            key: RGB(0x16171C), keyOpacity: 0.94, text: RGB(0xF5F5F7),
            special: RGB(0x383A44), specialText: RGB(0xFFFFFF),
            radius: 4, border: 1.0, face: .serif, darkAppearance: true),
        .init(
            id: "ob-night-gothic", name: "Night Gothic", category: .cybersigilism,
            background: RGB(0x050507), gradientEnd: RGB(0x121216),
            key: RGB(0x141418), keyOpacity: 1.0, text: RGB(0xC9CBD2),
            special: RGB(0x24242C), specialText: RGB(0xF2F2F5),
            radius: 2, border: 1.0, face: .serif, darkAppearance: true),
        .init(
            id: "ob-carbon-sigil", name: "Carbon Sigil", category: .cybersigilism,
            background: RGB(0x0E0E11), gradientEnd: RGB(0x1E1E24),
            key: RGB(0x25252C), keyOpacity: 0.92, text: RGB(0xEAEAEF),
            special: RGB(0x0A0A0C), specialText: RGB(0xD8DAE0),
            radius: 9, border: 0.5, face: .mono, darkAppearance: true),
        .init(
            id: "ob-void-slate", name: "Void Slate", category: .cybersigilism,
            background: RGB(0x0A0A0D), gradientEnd: RGB(0x191B21),
            key: RGB(0x1D1F26), keyOpacity: 0.96, text: RGB(0xDCDFE8),
            special: RGB(0x333642), specialText: RGB(0xFFFFFF),
            radius: 12, border: 0, face: .rounded, darkAppearance: true),

        // Ghost (5)
        .init(
            id: "gh-ghost-silver", name: "Ghost Silver", category: .cybersigilism,
            background: RGB(0xE6E7EB), gradientEnd: RGB(0xC7C9D1),
            key: RGB(0xFAFAFC), keyOpacity: 0.95, text: RGB(0x18181D),
            special: RGB(0xB4B7C2), specialText: RGB(0x101014),
            radius: 10, border: 0.5, face: .system, darkAppearance: false),
        .init(
            id: "gh-ethereal-mist", name: "Ethereal Mist", category: .cybersigilism,
            background: RGB(0xF2F3F6), gradientEnd: RGB(0xD8DBE3),
            key: RGB(0xFFFFFF), keyOpacity: 0.92, text: RGB(0x22232A),
            special: RGB(0xC2C6D2), specialText: RGB(0x14151A),
            radius: 14, border: 0.5, face: .rounded, darkAppearance: false),
        .init(
            id: "gh-pale-tribal", name: "Pale Tribal", category: .cybersigilism,
            background: RGB(0xDADCE2), gradientEnd: RGB(0xEFF0F4),
            key: RGB(0xF7F8FA), keyOpacity: 0.96, text: RGB(0x141519),
            special: RGB(0x32343D), specialText: RGB(0xFAFAFA),
            radius: 6, border: 1.0, face: .serif, darkAppearance: false),
        .init(
            id: "gh-frost-sigil", name: "Frost Sigil", category: .cybersigilism,
            background: RGB(0xCFD3DD), gradientEnd: RGB(0xE8EAF0),
            key: RGB(0xF4F6FA), keyOpacity: 0.90, text: RGB(0x1B1D24),
            special: RGB(0x9BA1B0), specialText: RGB(0x0F1014),
            radius: 8, border: 1.0, face: .mono, darkAppearance: false),
        .init(
            id: "gh-angel-steel", name: "Angel Steel", category: .cybersigilism,
            background: RGB(0xECEEF2), gradientEnd: RGB(0xBDC1CC),
            key: RGB(0xFFFFFF), keyOpacity: 0.96, text: RGB(0x16171B),
            special: RGB(0x8D92A0), specialText: RGB(0xFAFAFA),
            radius: 12, border: 0, face: .serif, darkAppearance: false),

        // Blood Chrome (5)
        .init(
            id: "bc-blood-chrome", name: "Blood Chrome", category: .cybersigilism,
            background: RGB(0x140608), gradientEnd: RGB(0x3B0D14),
            key: RGB(0x2A0F14), keyOpacity: 0.95, text: RGB(0xF2E8EA),
            special: RGB(0x7A1826), specialText: RGB(0xFFFFFF),
            radius: 6, border: 1.0, face: .serif, darkAppearance: true),
        .init(
            id: "bc-crimson-thorn", name: "Crimson Thorn", category: .cybersigilism,
            background: RGB(0x1E080B), gradientEnd: RGB(0x0A0506),
            key: RGB(0x3B1218), keyOpacity: 0.94, text: RGB(0xF7ECEE),
            special: RGB(0xB9B9C2), specialText: RGB(0x140608),
            radius: 4, border: 1.0, face: .system, darkAppearance: true),
        .init(
            id: "bc-dark-velvet", name: "Dark Velvet", category: .cybersigilism,
            background: RGB(0x24090E), gradientEnd: RGB(0x4D131D),
            key: RGB(0x190A0D), keyOpacity: 0.96, text: RGB(0xF0DDE0),
            special: RGB(0x6E1F2B), specialText: RGB(0xFAFAFA),
            radius: 10, border: 0.5, face: .serif, darkAppearance: true),
        .init(
            id: "bc-iron-garnet", name: "Iron Garnet", category: .cybersigilism,
            background: RGB(0x161214), gradientEnd: RGB(0x3D141C),
            key: RGB(0x2B2427), keyOpacity: 0.96, text: RGB(0xF2E9EB),
            special: RGB(0x8E2434), specialText: RGB(0xFFFFFF),
            radius: 5, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "bc-oxblood-steel", name: "Oxblood Steel", category: .cybersigilism,
            background: RGB(0x2E0B10), gradientEnd: RGB(0x110709),
            key: RGB(0xD8D4D6), keyOpacity: 0.92, text: RGB(0x1C070A),
            special: RGB(0x661621), specialText: RGB(0xFFFFFF),
            radius: 8, border: 0.5, face: .system, darkAppearance: true),

        // Iridescent (5)
        .init(
            id: "ir-prism-chrome", name: "Prism Chrome", category: .cybersigilism,
            background: RGB(0x161724), gradientEnd: RGB(0x2C223D),
            key: RGB(0x2B2D40), keyOpacity: 0.94, text: RGB(0xF1F2FA),
            special: RGB(0x685C8A), specialText: RGB(0xFFFFFF),
            radius: 10, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "ir-violet-sheen", name: "Violet Sheen", category: .cybersigilism,
            background: RGB(0x1D1830), gradientEnd: RGB(0x27354A),
            key: RGB(0xDCD8EB), keyOpacity: 0.90, text: RGB(0x161326),
            special: RGB(0x4F4873), specialText: RGB(0xFAFAFA),
            radius: 12, border: 0.5, face: .rounded, darkAppearance: true),
        .init(
            id: "ir-oil-slick", name: "Oil Slick", category: .cybersigilism,
            background: RGB(0x0D111A), gradientEnd: RGB(0x22162E),
            key: RGB(0x1D2230), keyOpacity: 0.96, text: RGB(0xE8EEF8),
            special: RGB(0x485B7A), specialText: RGB(0xFFFFFF),
            radius: 6, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "ir-arctic-alloy", name: "Arctic Alloy", category: .cybersigilism,
            background: RGB(0x222938), gradientEnd: RGB(0x362C47),
            key: RGB(0xE4E8F2), keyOpacity: 0.92, text: RGB(0x131622),
            special: RGB(0x525F80), specialText: RGB(0xFAFAFA),
            radius: 8, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "ir-spectrum-mist", name: "Spectrum Mist", category: .cybersigilism,
            background: RGB(0x1A1E2E), gradientEnd: RGB(0x2D2038),
            key: RGB(0x2A3046), keyOpacity: 0.95, text: RGB(0xF0EBF8),
            special: RGB(0x8C8AA8), specialText: RGB(0x0E0F16),
            radius: 14, border: 0.5, face: .rounded, darkAppearance: true),

        // Biomechanical (5)
        .init(
            id: "bm-titanium-rib", name: "Titanium Rib", category: .cybersigilism,
            background: RGB(0x191B1E), gradientEnd: RGB(0x32363D),
            key: RGB(0x2C3036), keyOpacity: 1.0, text: RGB(0xE6E9EF),
            special: RGB(0x636975), specialText: RGB(0xFAFAFA),
            radius: 4, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "bm-alloy-spine", name: "Alloy Spine", category: .cybersigilism,
            background: RGB(0x23262B), gradientEnd: RGB(0x121316),
            key: RGB(0x3B3F47), keyOpacity: 0.96, text: RGB(0xF3F5F8),
            special: RGB(0x898F9B), specialText: RGB(0x101114),
            radius: 6, border: 1.0, face: .system, darkAppearance: true),
        .init(
            id: "bm-steel-pulse", name: "Steel Pulse", category: .cybersigilism,
            background: RGB(0x101317), gradientEnd: RGB(0x232A33),
            key: RGB(0x1F252C), keyOpacity: 0.98, text: RGB(0xDCE4ED),
            special: RGB(0x414C5A), specialText: RGB(0xFFFFFF),
            radius: 3, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "bm-brushed-mecha", name: "Brushed Mecha", category: .cybersigilism,
            background: RGB(0x2E3137), gradientEnd: RGB(0x494E58),
            key: RGB(0xD3D7DF), keyOpacity: 0.92, text: RGB(0x14161A),
            special: RGB(0x22252A), specialText: RGB(0xEEF0F4),
            radius: 5, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "bm-graphite-core", name: "Graphite Core", category: .cybersigilism,
            background: RGB(0x15171A), gradientEnd: RGB(0x282B30),
            key: RGB(0x22252B), keyOpacity: 1.0, text: RGB(0xC8CDD6),
            special: RGB(0x4C515B), specialText: RGB(0xFFFFFF),
            radius: 8, border: 1.0, face: .rounded, darkAppearance: true),

        // Abyss (5)
        .init(
            id: "ab-abyss-chrome", name: "Abyss Chrome", category: .cybersigilism,
            background: RGB(0x0D0A14), gradientEnd: RGB(0x221A33),
            key: RGB(0x1F1A2C), keyOpacity: 0.96, text: RGB(0xEDEAF5),
            special: RGB(0x4A3C6B), specialText: RGB(0xFFFFFF),
            radius: 8, border: 0.5, face: .serif, darkAppearance: true),
        .init(
            id: "ab-deep-violet", name: "Deep Violet", category: .cybersigilism,
            background: RGB(0x140E21), gradientEnd: RGB(0x2B1E45),
            key: RGB(0x261D3B), keyOpacity: 0.95, text: RGB(0xF1ECF9),
            special: RGB(0x614D8F), specialText: RGB(0xFFFFFF),
            radius: 10, border: 0.5, face: .system, darkAppearance: true),
        .init(
            id: "ab-graphite-haze", name: "Graphite Haze", category: .cybersigilism,
            background: RGB(0x131218), gradientEnd: RGB(0x262330),
            key: RGB(0x282633), keyOpacity: 0.96, text: RGB(0xE6E4EE),
            special: RGB(0xB5B0C7), specialText: RGB(0x131218),
            radius: 6, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "ab-shadow-iris", name: "Shadow Iris", category: .cybersigilism,
            background: RGB(0x0B0912), gradientEnd: RGB(0x1D162E),
            key: RGB(0x1C1829), keyOpacity: 1.0, text: RGB(0xD8D2E8),
            special: RGB(0x3D3259), specialText: RGB(0xFAFAFA),
            radius: 12, border: 0, face: .rounded, darkAppearance: true),
        .init(
            id: "ab-midnight-steel", name: "Midnight Steel", category: .cybersigilism,
            background: RGB(0x10101A), gradientEnd: RGB(0x232036),
            key: RGB(0x2D2A42), keyOpacity: 0.94, text: RGB(0xF2F0F8),
            special: RGB(0x524B73), specialText: RGB(0xFFFFFF),
            radius: 4, border: 1.0, face: .serif, darkAppearance: true),

        // Corrupted Metal (5)
        .init(
            id: "cm-corrupted-steel", name: "Corrupted Steel", category: .cybersigilism,
            background: RGB(0x161614), gradientEnd: RGB(0x2B2926),
            key: RGB(0x292825), keyOpacity: 0.96, text: RGB(0xE8E5DE),
            special: RGB(0x57524A), specialText: RGB(0xFAFAFA),
            radius: 2, border: 1.5, face: .mono, darkAppearance: true),
        .init(
            id: "cm-raw-oxide", name: "Raw Oxide", category: .cybersigilism,
            background: RGB(0x1C1412), gradientEnd: RGB(0x36241F),
            key: RGB(0x2E221E), keyOpacity: 0.96, text: RGB(0xEFE5DF),
            special: RGB(0x6E493C), specialText: RGB(0xFFFFFF),
            radius: 3, border: 1.0, face: .mono, darkAppearance: true),
        .init(
            id: "cm-scratched-alloy", name: "Scratched Alloy", category: .cybersigilism,
            background: RGB(0x232221), gradientEnd: RGB(0x3F3D3A),
            key: RGB(0xC9C6C1), keyOpacity: 0.90, text: RGB(0x141312),
            special: RGB(0x4E4A44), specialText: RGB(0xF5F2EE),
            radius: 4, border: 1.0, face: .serif, darkAppearance: true),
        .init(
            id: "cm-fractured-chrome", name: "Fractured Chrome", category: .cybersigilism,
            background: RGB(0x10100F), gradientEnd: RGB(0x242322),
            key: RGB(0x1E1D1C), keyOpacity: 1.0, text: RGB(0xDDD9D2),
            special: RGB(0x8C877F), specialText: RGB(0x10100F),
            radius: 2, border: 1.5, face: .mono, darkAppearance: true),
        .init(
            id: "cm-rust-sigil", name: "Rust Sigil", category: .cybersigilism,
            background: RGB(0x1A1310), gradientEnd: RGB(0x2E1F19),
            key: RGB(0x332722), keyOpacity: 0.96, text: RGB(0xF0E6E0),
            special: RGB(0x7A4B38), specialText: RGB(0xFFFFFF),
            radius: 5, border: 1.0, face: .serif, darkAppearance: true),
    ]

    static let bundled: [Self] = cybersigilism + [
        .init(
            id: "Porcelain", category: .light, background: RGB(0xDDE3EB), key: RGB(0xFFFFFF),
            text: RGB(0x151E32), special: RGB(0xBCC9D9), specialText: RGB(0x151E32)),
        .init(
            id: "Oat", category: .light, background: RGB(0xEDE3D4), key: RGB(0xFFF9F3),
            text: RGB(0x493522), special: RGB(0xD6BEAC), specialText: RGB(0x493522), radius: 12, face: .serif),
        .init(
            id: "Ink", category: .dark, background: RGB(0x15151E), key: RGB(0x363744),
            text: RGB(0xFFFFFF), special: RGB(0x54576A), specialText: RGB(0xFFFFFF), darkAppearance: true),
        .init(
            id: "Terminal", category: .dark, background: RGB(0x0D1C1A), key: RGB(0x132A25),
            text: RGB(0x9DFBC6), special: RGB(0x235343), specialText: RGB(0xFFFFFF), radius: 4, border: 1,
            face: .mono, darkAppearance: true),
        .init(
            id: "Lilac", category: .color, background: RGB(0xB5A1F2), key: RGB(0xF4EDFF),
            text: RGB(0x32235E), special: RGB(0x6746AF), specialText: RGB(0xFFFFFF), radius: 14,
            face: .rounded),
        .init(
            id: "Tangerine", category: .color, background: RGB(0xFF924E), key: RGB(0xFFEDC2),
            text: RGB(0x60250E), special: RGB(0xA03913), specialText: RGB(0xFFFFFF), radius: 10,
            face: .rounded),
    ]
}

extension KeyboardTheme {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        name = try values.decodeIfPresent(String.self, forKey: .name)
        category = try values.decode(Category.self, forKey: .category)
        background = try values.decode(RGB.self, forKey: .background)
        gradientEnd = try values.decodeIfPresent(RGB.self, forKey: .gradientEnd)
        image = try values.decodeIfPresent(Data.self, forKey: .image)
        key = try values.decode(RGB.self, forKey: .key)
        let opacity = try values.decodeIfPresent(Double.self, forKey: .keyOpacity) ?? 1
        keyOpacity = min(1, max(0, opacity))
        text = try values.decode(RGB.self, forKey: .text)
        special = try values.decode(RGB.self, forKey: .special)
        specialText = try values.decode(RGB.self, forKey: .specialText)
        radius = try values.decode(Double.self, forKey: .radius)
        border = try values.decode(Double.self, forKey: .border)
        face = try values.decode(Face.self, forKey: .face)
        darkAppearance = try values.decode(Bool.self, forKey: .darkAppearance)
    }
}

struct KeyboardPreferences: Codable, Hashable, Sendable {
    var theme = KeyboardTheme.bundled[0]
    var style = TextStyle.plain
}
