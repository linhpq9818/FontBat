import Foundation

enum WidgetSize: String, CaseIterable, Codable, Sendable {
    case small = "Small"
    case medium = "Medium"
    case large = "Large"
    case circle = "Lock Screen circle"
    case rectangle = "Lock Screen rectangle"
    case inline = "Lock Screen inline"
    var accessory: Bool { self == .circle || self == .rectangle || self == .inline }
    var ratio: Double {
        switch self {
        case .small, .circle: 1
        case .medium: 2.13
        case .large: 1.05
        case .rectangle: 2.4
        case .inline: 6
        }
    }
}

enum WidgetTemplate: String, CaseIterable, Codable, Sendable {
    case digital = "Digital clock"
    case analog = "Analog clock"
    case calendar = "Calendar"
    case date = "Date"
    case photo = "Photo"
    case text = "Custom text"
    case quote = "Quote"
    case countdown = "Countdown"
    case battery = "Battery"
    var category: String {
        switch self {
        case .digital, .analog: "Clocks"
        case .calendar, .date, .countdown: "Dates"
        case .text, .quote, .photo: "Personal"
        case .battery: "Device"
        }
    }
    var sizes: [WidgetSize] {
        switch self {
        case .photo, .calendar: [.small, .medium, .large]
        case .analog: [.small, .medium, .large, .circle, .rectangle]
        default: WidgetSize.allCases
        }
    }
}

struct WidgetDesign: Codable, Identifiable, Hashable, Sendable {
    enum Alignment: String, CaseIterable, Codable, Sendable {
        case left = "Left"
        case center = "Center"
        case right = "Right"
    }
    var id = UUID().uuidString
    var template: WidgetTemplate
    var name = ""
    var size = WidgetSize.small
    var face = KeyboardTheme.Face.rounded
    var text = RGB(0xffffff)
    var background = RGB(0x45359e)
    var gradient: RGB? = RGB(0x9053cb)
    var image: Data?
    var alignment = Alignment.center
    var content = ""
    var deadline = Date.now.addingTimeInterval(86400)
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    var label: String { name.isEmpty ? template.rawValue : name }
    var valid: Bool {
        switch template {
        case .text, .quote: !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .photo: image != nil
        default: true
        }
    }
    static let kind = "FontBatDesign"
    static let indexFile = "widget-index.json"
    var file: String { "widget-" + id + ".json" }

    /// 48 functional Cybersigilism widget presets (6 per signature collection).
    static let cybersigilismPresets: [(collection: String, design: WidgetDesign)] = {
        struct Spec {
            let collection: String
            let prefix: String
            let bg: Int
            let grad: Int
            let ink: Int
            let quote: String
            let label: String
        }
        let specs: [Spec] = [
            Spec(collection: "Liquid Chrome", prefix: "lc", bg: 0x16171B, grad: 0x454954, ink: 0xF5F6FA, quote: "Molten silence, forged in silver.", label: "Liquid Chrome"),
            Spec(collection: "Obsidian", prefix: "ob", bg: 0x070709, grad: 0x1F2028, ink: 0xECECF0, quote: "Shadow holds every sharp edge.", label: "Obsidian"),
            Spec(collection: "Ghost", prefix: "gh", bg: 0xE7E8EE, grad: 0xBDC0CC, ink: 0x16171C, quote: "Weightless form in pale metal.", label: "Ghost"),
            Spec(collection: "Blood Chrome", prefix: "bc", bg: 0x180709, grad: 0x52121B, ink: 0xF6EAEC, quote: "Crimson light across cold steel.", label: "Blood Chrome"),
            Spec(collection: "Iridescent", prefix: "ir", bg: 0x17182B, grad: 0x3D2D59, ink: 0xF2EFFA, quote: "Refraction between dusk and alloy.", label: "Iridescent"),
            Spec(collection: "Biomechanical", prefix: "bm", bg: 0x1A1C20, grad: 0x3D424B, ink: 0xECEFF4, quote: "Precision carved like anatomy.", label: "Biomechanical"),
            Spec(collection: "Abyss", prefix: "ab", bg: 0x0D0A16, grad: 0x2F234A, ink: 0xEFEBF7, quote: "Deep violet under dark chrome.", label: "Abyss"),
            Spec(collection: "Corrupted Metal", prefix: "cm", bg: 0x171412, grad: 0x40332C, ink: 0xEFE9E4, quote: "Every scratch becomes a sigil.", label: "Corrupted Metal"),
        ]
        var result: [(collection: String, design: WidgetDesign)] = []
        for s in specs {
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-digital", template: .digital, name: "\(s.collection) Digital",
                    size: .medium, face: .system, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .center)
            ))
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-analog", template: .analog, name: "\(s.collection) Analog",
                    size: .small, face: .serif, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .center)
            ))
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-date", template: .date, name: "\(s.collection) Date",
                    size: .small, face: .serif, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .left)
            ))
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-calendar", template: .calendar, name: "\(s.collection) Calendar",
                    size: .medium, face: .mono, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .center)
            ))
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-quote", template: .quote, name: "\(s.collection) Quote",
                    size: .medium, face: .serif, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .center, content: s.quote)
            ))
            result.append((
                s.collection,
                WidgetDesign(
                    id: "\(s.prefix)-w-text", template: .text, name: "\(s.collection) Sigil",
                    size: .small, face: .rounded, text: RGB(s.ink), background: RGB(s.bg),
                    gradient: RGB(s.grad), alignment: .center, content: "⊹ \(s.label) ⊹")
            ))
        }
        return result
    }()
}

struct WidgetReference: Codable, Sendable {
    let id: String
    let name: String
    let size: WidgetSize
    init(_ design: WidgetDesign) {
        id = design.id
        name = design.label
        size = design.size
    }
}

struct BatteryReading: Codable, Equatable, Sendable {
    let percent: Int
    let recorded: Date
    static let file = "battery.json"
}
