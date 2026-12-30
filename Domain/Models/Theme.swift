import Foundation

struct CollectionStyle: RawRepresentable, Hashable, Codable, Sendable, Identifiable {
    let rawValue: String
    var id: String { rawValue }

    static let legacy = ["Minimal", "Dark", "Pastel", "Cute", "Retro", "Nature", "Gradient", "Monochrome"]
        .map { Self(rawValue: $0) }
    static let allCases = legacy + CybersigilCollection.allCases.map { Self(rawValue: $0.rawValue) }
}

struct Artwork: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let category: CollectionStyle
    let title: String
    let legacyPalette: Palette?

    var isLegacy: Bool { legacyPalette != nil }
    var aspectRatio: Double { isLegacy ? 0.5 : 9.0 / 16.0 }
    var previewPack: Artwork {
        Self.packs.first { $0.category == category } ?? self
    }
    var wallpaper: String { (isLegacy ? title : id) + ".jpg" }
    var glyphs: [IconGlyph] { isLegacy ? Array(IconGlyph.allCases.prefix(8)) : IconGlyph.allCases }
    func icon(_ glyph: IconGlyph) -> String {
        (isLegacy ? title : id) + "-" + glyph.rawValue + (isLegacy ? ".png" : ".jpg")
    }

    // Saved themes originally encoded both artwork fields as a category string.
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let id = try container.decode(String.self)
        guard let artwork = Self.byID[id] else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown artwork: \(id)")
        }
        self = artwork
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(id)
    }

    private init(id: String, category: CollectionStyle, title: String, palette: Palette? = nil) {
        self.id = id
        self.category = category
        self.title = title
        legacyPalette = palette
    }

    static let legacy: [Self] = {
        let titles = ["Sand", "Orbit", "Cloud", "Peach", "Fever", "Pine", "Prism", "Slate"]
        let palettes = [
            Palette(0xeee9dc, 0xf7ce9c, 0x5c4534), Palette(0x0b122a, 0x423f80, 0xffffff),
            Palette(0xffe5f3, 0xb3cdfa, 0x453269), Palette(0xffa8be, 0xffda9d, 0x78243e),
            Palette(0xffc26e, 0xeb6747, 0x432734), Palette(0xbad7ba, 0xfbe096, 0x0c4032),
            Palette(0x5a3af0, 0xc82579, 0xffffff), Palette(0xe2e3e6, 0xa7aab2, 0x1c1c24)
        ]
        return CollectionStyle.legacy.enumerated().map { index, category in
            Self(id: category.rawValue, category: category, title: titles[index], palette: palettes[index])
        }
    }()

    static let wallpapers: [Self] = CybersigilCollection.allCases.flatMap { collection in
        let titles = ["Crest", "Waves", "Spine", "Rings", "Vortex", "Wings", "Crown", "Current", "Knot", "Orbit"]
        let originalTitles = [4: "Ripples", 7: "Droplets"]
        return titles.enumerated().map { index, name in
            let id = String(format: "%@_wp_%02d", collection.prefix, index + 1)
            let title = collection == .liquidChrome ? originalTitles[index] ?? name : name
            return Self(id: id, category: .init(rawValue: collection.rawValue), title: title)
        }
    } + legacy

    static let packs: [Self] = CybersigilCollection.allCases.flatMap { collection in
        ["Halo", "Thorns"].enumerated().map { index, name in
            Self(id: "\(collection.prefix)_ip_\(index + 1)", category: .init(rawValue: collection.rawValue),
                 title: "\(collection.rawValue) \(name)")
        }
    } + legacy

    private static let byID = Dictionary(uniqueKeysWithValues:
        (wallpapers + packs.filter { !$0.isLegacy }).map { ($0.id, $0) })
}

extension CybersigilCollection {
    var prefix: String {
        switch self {
        case .liquidChrome: "lc"
        case .obsidian: "ob"
        case .ghost: "gh"
        case .bloodChrome: "bc"
        case .iridescent: "ir"
        case .biomechanical: "bm"
        case .abyss: "ab"
        case .corruptedMetal: "cm"
        }
    }
}

enum IconGlyph: String, CaseIterable, Identifiable, Sendable {
    case phone = "Phone"
    case messages = "Messages"
    case camera = "Camera"
    case music = "Music"
    case mail = "Mail"
    case clock = "Clock"
    case photos = "Photos"
    case notes = "Notes"
    case calendar = "Calendar"
    case maps = "Maps"
    case contacts = "Contacts"
    case settings = "Settings"
    case browser = "Browser"
    case files = "Files"
    case calculator = "Calculator"
    case weather = "Weather"
    case podcasts = "Podcasts"
    case reminders = "Reminders"
    case home = "Home"
    case video = "Video"
    case wallet = "Wallet"
    case books = "Books"
    case compass = "Compass"
    case health = "Health"
    case search = "Search"
    case chat = "Chat"
    case fitness = "Fitness"
    case store = "Store"
    case travel = "Travel"
    case social = "Social"
    var id: Self { self }
}

struct Palette: Codable, Hashable, Sendable {
    var background: RGB
    var accent: RGB
    var ink: RGB
    init(background: RGB, accent: RGB, ink: RGB) {
        self.background = background
        self.accent = accent
        self.ink = ink
    }
    init(_ background: Int, _ accent: Int, _ ink: Int) {
        self.background = RGB(background)
        self.accent = RGB(accent)
        self.ink = RGB(ink)
    }
}

struct Theme: Codable, Identifiable, Hashable, Sendable {
    var id: String
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    var name: String
    var category: CollectionStyle
    var wallpaper: Artwork
    var pack: Artwork
    var widgets: [WidgetDesign]
    var keyboard: KeyboardTheme
    var font: TextStyle
    var palette: Palette

    static let catalog: [Theme] = signatureThemes + legacyThemes

    private static let legacyThemes: [Theme] = Artwork.legacy.enumerated().compactMap { index, style in
        guard let palette = style.legacyPalette else { return nil }
        let keyboards = [1, 2, 4, 4, 5, 3, 4, 0]
        let fonts: [TextStyle] = [.plain, .gothic, .script, .hearts, .bold, .italic, .double, .mono]
        var clock = WidgetDesign(template: index.isMultiple(of: 2) ? .digital : .analog)
        clock.id = style.title + "-clock"
        clock.background = palette.background
        clock.gradient = palette.accent
        clock.text = palette.ink
        clock.size = .medium
        clock.name = style.title + " clock"
        var date = clock
        date.id = style.title + "-date"
        date.name = style.title + " date"
        date.template = .date
        date.size = .small
        return Theme(
            id: style.title, name: style.title, category: style.category, wallpaper: style, pack: style,
            widgets: [clock, date], keyboard: KeyboardTheme.bundled[keyboards[index]],
            font: fonts[index], palette: palette)
    }

    private static let signatureThemes: [Theme] = CybersigilCollection.allCases.flatMap { collection in
        let category = CollectionStyle(rawValue: collection.rawValue)
        let wallpapers = Artwork.wallpapers.filter { $0.category == category }
        let packs = Artwork.packs.filter { $0.category == category }
        let widgets = WidgetDesign.cybersigilismPresets.filter { $0.collection == collection.rawValue }.map(\.design)
        let keyboards = KeyboardTheme.cybersigilism.filter { $0.id.hasPrefix(collection.prefix + "-") }
        let fonts: [TextStyle] = [.boldGothic, .script, .mono]
        let choices = [0, 5, 9]
        return choices.enumerated().map { index, choice in
            let wallpaper = wallpapers[choice]
            let id = "\(collection.prefix)-theme-\(index + 1)"
            var clock = widgets[index == 1 ? 1 : 0]
            var companion = widgets[index == 2 ? 3 : 2]
            clock.id = id + "-clock"
            companion.id = id + "-companion"
            let palette = Palette(background: clock.background, accent: clock.gradient ?? clock.background, ink: clock.text)
            return Theme(
                id: id, name: "\(collection.rawValue) · \(wallpaper.title)", category: category,
                wallpaper: wallpaper, pack: packs[index % 2], widgets: [clock, companion],
                keyboard: keyboards[index], font: fonts[index], palette: palette)
        }
    }

    func copy() -> Theme {
        var duplicate = self
        duplicate.id = UUID().uuidString
        duplicate.widgets = widgets.map { widget in
            var design = widget
            design.id = UUID().uuidString
            return design
        }
        return duplicate
    }
}

struct ThemeProgress: Codable, Sendable {
    var wallpaperConfirmed = false
    var iconsConfirmed = false
    var widgetsConfirmed = false
}

struct PersonalLibrary: Codable, Sendable {
    var widgets: [WidgetDesign] = []
    var themes: [Theme] = []
    var selected: String?
    var progress: [String: ThemeProgress] = [:]
}
