import Foundation

enum TextStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case plain = "Plain"
    case bold = "Bold"
    case italic = "Italic"
    case boldItalic = "Bold Italic"
    case mono = "Monospace"
    case script = "Cursive"
    case boldScript = "Bold Cursive"
    case gothic = "Gothic"
    case boldGothic = "Bold Gothic"
    case double = "Double-struck"
    case sans = "Sans-serif"
    case sansBold = "Sans Bold"
    case sansItalic = "Sans Italic"
    case sansBoldItalic = "Sans Bold Italic"
    case circle = "Circled"
    case negativeCircle = "Dark Circled"
    case squared = "Squared"
    case negativeSquare = "Dark Squared"
    case parenthesized = "Parenthesized"
    case smallCaps = "Small Caps"
    case wide = "Full-width"
    case thorns = "Thorns"
    case wings = "Wings"
    case crosses = "Crosses"
    case eclipse = "Eclipse"
    case hearts = "Hearts"
    case stars = "Stars"
    var id: Self { self }

    enum Category: String, CaseIterable {
        case all = "All", classic = "Classic", gothic = "Gothic", decorative = "Decorative"
    }

    var category: Category {
        switch self {
        case .gothic, .boldGothic, .script, .boldScript, .thorns, .crosses: .gothic
        case .circle, .negativeCircle, .squared, .negativeSquare, .parenthesized,
            .wide, .wings, .eclipse, .hearts, .stars:
            .decorative
        default: .classic
        }
    }

    func transform(_ input: String) -> String {
        if self == .plain || input.isEmpty { return input }
        switch self {
        case .hearts: return "♡" + input + "♡"
        case .stars: return "✦" + input + "✦"
        case .thorns: return "† " + input + " †"
        case .wings: return "꧁ " + input + " ꧂"
        case .crosses: return "⸸ " + input + " ⸸"
        case .eclipse: return "☽ " + input + " ☾"
        default: break
        }
        guard let table = Self.tables[self] else { return input }
        if input.utf8.count == 1, let byte = input.utf8.first {
            return table[Int(byte)]
        }
        var output = ""
        output.reserveCapacity(input.utf8.count)
        var count = 0
        for character in input {
            count += 1
            if count.isMultiple(of: 256), Task.isCancelled { return input }
            if let ascii = character.asciiValue, character.unicodeScalars.count == 1 {
                output.append(contentsOf: table[Int(ascii)])
            } else {
                output.append(character)
            }
        }
        return output
    }

    static func prepareMappings() { _ = tables }

    private static let tables = Dictionary(
        uniqueKeysWithValues: allCases.map { style in
            (
                style,
                (0..<128).map { code in
                    let scalar = style.styled(UInt32(code)) ?? Unicode.Scalar(UInt8(code))
                    return String(scalar)
                }
            )
        })

    private static let smallCapsMap: [UInt32: UInt32] = [
        97: 0x1D00, 98: 0x0299, 99: 0x1D04, 100: 0x1D05, 101: 0x1D07,
        102: 0xA730, 103: 0x0262, 104: 0x029C, 105: 0x026A, 106: 0x1D0A,
        107: 0x1D0B, 108: 0x029F, 109: 0x1D0D, 110: 0x0274, 111: 0x1D0F,
        112: 0x1D18, 113: 0x01EB, 114: 0x0280, 115: 0xA731, 116: 0x1D1B,
        117: 0x1D1C, 118: 0x1D20, 119: 0x1D21, 120: 0x0078, 121: 0x028F,
        122: 0x1D22,
    ]

    private func styled(_ code: UInt32) -> Unicode.Scalar? {
        if self == .wide, (33...126).contains(code) {
            return Unicode.Scalar(code + 0xFEE0)
        }
        if self == .smallCaps, let mapped = Self.smallCapsMap[code] {
            return Unicode.Scalar(mapped)
        }
        if (48...57).contains(code) {
            switch self {
            case .circle: return Unicode.Scalar(code == 48 ? 0x24EA : 0x2460 + code - 49)
            case .negativeCircle: return Unicode.Scalar(code == 48 ? 0x24FF : 0x2776 + code - 49)
            case .bold: return Unicode.Scalar(0x1D7CE + code - 48)
            case .mono: return Unicode.Scalar(0x1D7F6 + code - 48)
            case .double: return Unicode.Scalar(0x1D7D8 + code - 48)
            case .sans: return Unicode.Scalar(0x1D7E2 + code - 48)
            case .sansBold: return Unicode.Scalar(0x1D7EC + code - 48)
            default: return nil
            }
        }
        let upper = (65...90).contains(code)
        guard upper || (97...122).contains(code) else { return nil }
        let offset = code - (upper ? 65 : 97)
        let base: UInt32
        let exceptions: [UInt32: UInt32]
        switch self {
        case .bold:
            base = 0x1D400
            exceptions = [:]
        case .italic:
            base = 0x1D434
            exceptions = [104: 0x210E]
        case .boldItalic:
            base = 0x1D468
            exceptions = [:]
        case .mono:
            base = 0x1D670
            exceptions = [:]
        case .script:
            base = 0x1D49C
            exceptions = [
                66: 0x212C, 69: 0x2130, 70: 0x2131, 72: 0x210B, 73: 0x2110,
                76: 0x2112, 77: 0x2133, 82: 0x211B, 101: 0x212F, 103: 0x210A, 111: 0x2134,
            ]
        case .boldScript:
            base = 0x1D4D0
            exceptions = [:]
        case .gothic:
            base = 0x1D504
            exceptions = [67: 0x212D, 72: 0x210C, 73: 0x2111, 82: 0x211C, 90: 0x2128]
        case .boldGothic:
            base = 0x1D56C
            exceptions = [:]
        case .double:
            base = 0x1D538
            exceptions = [67: 0x2102, 72: 0x210D, 78: 0x2115, 80: 0x2119, 81: 0x211A, 82: 0x211D, 90: 0x2124]
        case .sans:
            base = 0x1D5A0
            exceptions = [:]
        case .sansBold:
            base = 0x1D5D4
            exceptions = [:]
        case .sansItalic:
            base = 0x1D608
            exceptions = [:]
        case .sansBoldItalic:
            base = 0x1D63C
            exceptions = [:]
        case .circle:
            base = 0x24B6
            exceptions = [:]
        case .negativeCircle:
            return Unicode.Scalar(0x1F150 + offset)
        case .squared:
            return Unicode.Scalar(0x1F130 + offset)
        case .negativeSquare:
            return Unicode.Scalar(0x1F170 + offset)
        case .parenthesized:
            return upper ? nil : Unicode.Scalar(0x249C + offset)
        default: return nil
        }
        return Unicode.Scalar(exceptions[code] ?? (base + offset + (upper ? 0 : 26)))
    }
}

struct SymbolCategory: Identifiable, Sendable {
    let id: String
    let name: String
    let items: [String]
}

struct TextFramePreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let category: String
    let prefix: String
    let suffix: String

    func apply(to text: String) -> String {
        let value = text.isEmpty ? "FontBat" : text
        return prefix + value + suffix
    }

    /// 40 reusable decorative text frames supporting arbitrary user-entered text.
    static let all: [Self] = [
        // Symmetrical (6)
        .init(id: "sym-1", name: "Sharp Diamond", category: "Symmetrical", prefix: "◆ ", suffix: " ◆"),
        .init(id: "sym-2", name: "Spark Brackets", category: "Symmetrical", prefix: "⊹ ✦ ", suffix: " ✦ ⊹"),
        .init(id: "sym-3", name: "Double Lines", category: "Symmetrical", prefix: "══ ", suffix: " ══"),
        .init(id: "sym-4", name: "Blade Pair", category: "Symmetrical", prefix: "《 ", suffix: " 》"),
        .init(id: "sym-5", name: "Mirrored Hook", category: "Symmetrical", prefix: "⟮ ", suffix: " ⟯"),
        .init(id: "sym-6", name: "Arcs", category: "Symmetrical", prefix: "╰─ ", suffix: " ─╯"),

        // Asymmetrical (6)
        .init(id: "asy-1", name: "Arrow Lead", category: "Asymmetrical", prefix: "→ ", suffix: " ⊹"),
        .init(id: "asy-2", name: "Cross Offset", category: "Asymmetrical", prefix: "† ", suffix: " ✧"),
        .init(id: "asy-3", name: "Slash Entry", category: "Asymmetrical", prefix: "／ ", suffix: " ✦"),
        .init(id: "asy-4", name: "Crescent Tail", category: "Asymmetrical", prefix: "◈ ", suffix: " ☾"),
        .init(id: "asy-5", name: "Stepped Edge", category: "Asymmetrical", prefix: "┌─ ", suffix: " ┘"),
        .init(id: "asy-6", name: "Point Break", category: "Asymmetrical", prefix: "⟐ ", suffix: " ▸"),

        // Gothic (6)
        .init(id: "got-1", name: "Cathedral", category: "Gothic", prefix: "✞ ", suffix: " ✞"),
        .init(id: "got-2", name: "Inverted Cross", category: "Gothic", prefix: "⸸ ", suffix: " ⸸"),
        .init(id: "got-3", name: "Double Dagger", category: "Gothic", prefix: "‡ ", suffix: " ‡"),
        .init(id: "got-4", name: "Iron Gates", category: "Gothic", prefix: "⧼† ", suffix: " †⧽"),
        .init(id: "got-5", name: "Relic", category: "Gothic", prefix: "✠ ", suffix: " ✠"),
        .init(id: "got-6", name: "Crypt", category: "Gothic", prefix: "†══ ", suffix: " ══†"),

        // Wings (6)
        .init(id: "wng-1", name: "Classic Wings", category: "Wings", prefix: "꧁ ", suffix: " ꧂"),
        .init(id: "wng-2", name: "Razor Wings", category: "Wings", prefix: "༺ ", suffix: " ༻"),
        .init(id: "wng-3", name: "Open Span", category: "Wings", prefix: "≪⋆ ", suffix: " ⋆≫"),
        .init(id: "wng-4", name: "Tribal Plume", category: "Wings", prefix: "彡 ", suffix: " 彡"),
        .init(id: "wng-5", name: "Sharp Crest", category: "Wings", prefix: "⪻ ", suffix: " ⪼"),
        .init(id: "wng-6", name: "Feather Line", category: "Wings", prefix: "╰⊹ ", suffix: " ⊹╯"),

        // Celestial (6)
        .init(id: "cel-1", name: "Twin Moons", category: "Celestial", prefix: "☽ ", suffix: " ☾"),
        .init(id: "cel-2", name: "Eclipse", category: "Celestial", prefix: "☾✦ ", suffix: " ✦☽"),
        .init(id: "cel-3", name: "North Star", category: "Celestial", prefix: "✦ ", suffix: " ✦"),
        .init(id: "cel-4", name: "Constellation", category: "Celestial", prefix: "⋆⁺₊ ", suffix: " ₊⁺⋆"),
        .init(id: "cel-5", name: "Solar Ring", category: "Celestial", prefix: "◎ ", suffix: " ◎"),
        .init(id: "cel-6", name: "Orbit", category: "Celestial", prefix: "✧° ", suffix: " °✧"),

        // Ornamental Dividers (5)
        .init(id: "div-1", name: "Chrome Line", category: "Dividers", prefix: "━━ ", suffix: " ━━"),
        .init(id: "div-2", name: "Sigil Dash", category: "Dividers", prefix: "─⊹─ ", suffix: " ─⊹─"),
        .init(id: "div-3", name: "Thorn Rule", category: "Dividers", prefix: "──✦── ", suffix: " ──✦──"),
        .init(id: "div-4", name: "Split Bar", category: "Dividers", prefix: "‖ ", suffix: " ‖"),
        .init(id: "div-5", name: "Spindle", category: "Dividers", prefix: "──◆── ", suffix: " ──◆──"),

        // Minimal Borders (5)
        .init(id: "min-1", name: "Corner Box", category: "Minimal", prefix: "「 ", suffix: " 」"),
        .init(id: "min-2", name: "Tall Frame", category: "Minimal", prefix: "『 ", suffix: " 』"),
        .init(id: "min-3", name: "Lens", category: "Minimal", prefix: "【 ", suffix: " 】"),
        .init(id: "min-4", name: "Angle Pair", category: "Minimal", prefix: "〈 ", suffix: " 〉"),
        .init(id: "min-5", name: "Pinch", category: "Minimal", prefix: "〔 ", suffix: " 〕"),
    ]
}

enum SpecialText {
    static let symbols = "♡ ♥ ✦ ★ ☆ ☾ ☀ ✿ ❀ ♪ ∞ ✓ → ↗︎ ◆ △ ✧ ☁︎ ☺︎ ✈︎".components(separatedBy: " ")
    static let kaomoji = ["(˶ᵔ ᵕ ᵔ˶)", "¯\\_(ツ)_/¯", "(づ｡◕‿‿◕｡)づ", "(╥﹏╥)", "(ง •̀_•́)ง", "ʕ•ᴥ•ʔ"]

    /// 100 curated Cybersigilism Unicode compositions across 10 categories (10 per category).
    static let cybersigilismCategories: [SymbolCategory] = [
        SymbolCategory(id: "gothic", name: "Gothic", items: [
            "† ⸸ †", "✞ ══ ✞", "‡ ✠ ‡", "†·✞·†", "⸸──⸸",
            "✠───✠", "†⊹✞⊹†", "‡ ✦ ‡", "✞⊹†⊹✞", "⸸·✦·⸸",
        ]),
        SymbolCategory(id: "tribal", name: "Tribal", items: [
            "༺✦༻", "꧁✧꧂", "⪻◆⪼", "╰⊹✦⊹╯", "≪━◆━≫",
            "⟮†⟯", "《⊹》", "彡✦彡", "⧼◆⧽", "╰──◆──╯",
        ]),
        SymbolCategory(id: "celestial", name: "Celestial", items: [
            "☽ ✦ ☾", "⋆⁺₊✧₊⁺⋆", "☾·˚·☽", "✦°◎°✦", "✧☾⊹☽✧",
            "⋆.ೃ࿔*:･", "⁺‧₊☽ ☾₊‧⁺", "◎ ── ✦", "☾ ✧ ⋆", "⋆✦⋆✦⋆",
        ]),
        SymbolCategory(id: "wings", name: "Wings", items: [
            "꧁   ꧂", "༺   ༻", "≪⋆   ⋆≫", "╰⊹   ⊹╯", "彡   彡",
            "⪻   ⪼", "╭✦   ✦╮", "《✧   ✧》", "⌒✦   ✦⌒", "‹‹   ››",
        ]),
        SymbolCategory(id: "thorns", name: "Thorns", items: [
            "†─⊹─†", "⟐─✦─⟐", "▸━◆━◂", "⊹═†═⊹", "╰†─†╯",
            "×─✦─×", "⸸━⊹━⸸", "⟐━×━⟐", "›─†─‹", "┼─◆─┼",
        ]),
        SymbolCategory(id: "crosses", name: "Crosses", items: [
            "†", "‡", "✞", "✟", "✠",
            "⸸", "✚", "✛", "✝", "┼",
        ]),
        SymbolCategory(id: "stars", name: "Stars", items: [
            "✦", "✧", "⋆", "✩", "✪",
            "✫", "✬", "✭", "✮", "✯",
        ]),
        SymbolCategory(id: "abstract", name: "Abstract", items: [
            "◈ ◊ ◈", "⟐ ⊹ ⟐", "◇━◆━◇", "⟡ ✧ ⟡", "△ ▽ △",
            "◎ ● ◎", "⬡ ⬢ ⬡", "⌘ ⊹ ⌘", "∞ ✦ ∞", "⏣ ─ ⏣",
        ]),
        SymbolCategory(id: "metallic", name: "Metallic", items: [
            "━━◆━━", "══╬══", "═━✦━═", "‖ ◈ ‖", "┌─◆─┐",
            "└─◆─┘", "╠━✦━╣", "╭━◊━╮", "╰━◊━╯", "┃ ⊹ ┃",
        ]),
        SymbolCategory(id: "separators", name: "Separators", items: [
            "────── ✦ ──────", "━━━━━ ◆ ━━━━━", "─── ☽ ☾ ───", "── ⊹ ──", "═══ † ═══",
            "· · ✦ · ·", "─ ─ ◇ ─ ─", "══ ✧ ══", "── ⸸ ──", "─── ◈ ───",
        ]),
    ]
}
