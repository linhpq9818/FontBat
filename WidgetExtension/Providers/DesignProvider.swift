import UIKit
import WidgetKit

struct DesignProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> DesignEntry {
        DesignEntry(date: .now, design: WidgetDesign(template: .digital), battery: nil, image: nil)
    }

    func snapshot(for configuration: DesignIntent, in context: Context) async -> DesignEntry {
        await DesignReader.shared.entry(id: configuration.design?.id, size: context.family.size)
    }

    func timeline(for configuration: DesignIntent, in context: Context) async -> Timeline<DesignEntry> {
        let first = await DesignReader.shared.entry(id: configuration.design?.id, size: context.family.size)
        let now = first.date
        var entries = [first]
        var policy = TimelineReloadPolicy.never
        if #available(iOS 18, *), first.design.template == .digital {
            let tomorrow = Calendar.current.date(
                byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))
            return Timeline(entries: entries, policy: tomorrow.map(TimelineReloadPolicy.after) ?? .atEnd)
        }
        switch first.design.template {
        case .analog, .digital:
            entries.reserveCapacity(73)
            let start = floor(now.timeIntervalSince1970 / 300) * 300
            for n in 1...72 {
                entries.append(
                    DesignEntry(
                        date: Date(timeIntervalSince1970: start + Double(n * 300)),
                        design: first.design, battery: nil, image: first.image))
            }
            policy = .atEnd
        case .calendar, .date:
            let calendar = Calendar.current
            if let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) {
                policy = .after(tomorrow)
            }
        case .countdown:
            if first.design.deadline > now {
                entries.append(
                    DesignEntry(
                        date: first.design.deadline, design: first.design, battery: nil, image: first.image))
            }
        case .battery, .photo, .text, .quote: break
        }
        return Timeline(entries: entries, policy: policy)
    }
}

// The extension can receive a snapshot and timeline request for the same design.
// Keep just one prepared photo, independent of the number of saved widgets.
actor DesignReader {
    static let shared = DesignReader()
    private let storage = SharedStorage()
    private var indexVersion: SharedStorage.Version?
    private var references: [WidgetReference] = []
    private var cached: (file: String, version: SharedStorage.Version, design: WidgetDesign, image: UIImage?)?

    func index() -> [WidgetReference] {
        let version = storage.version(WidgetDesign.indexFile)
        if let version, version == indexVersion { return references }
        references = storage.read(WidgetDesign.indexFile) ?? []
        indexVersion = references.isEmpty ? nil : version
        return references
    }

    func entry(id: String?, size: WidgetSize) -> DesignEntry {
        let list = index()
        let selected = list.first { $0.id == id } ?? list.first { $0.size == size }
        var design = WidgetDesign(template: .digital)
        var image: UIImage?
        if let selected {
            let file = "widget-" + selected.id + ".json"
            let version = storage.version(file)
            if let cached, cached.file == file, cached.version == version {
                design = cached.design
                image = cached.image
            } else if var value: WidgetDesign = storage.read(file) {
                image = value.image.flatMap { UIImage(data: $0)?.preparingForDisplay() }
                value.image = nil
                design = value
                if let version {
                    cached = (file, version, value, image)
                } else {
                    cached = nil
                }
            } else {
                cached = nil
            }
        } else {
            cached = nil
        }
        if !design.template.sizes.contains(size) {
            design = WidgetDesign(template: .digital)
            image = nil
        }
        let battery: BatteryReading? = design.template == .battery ? storage.read(BatteryReading.file) : nil
        return DesignEntry(date: .now, design: design, battery: battery, image: size.accessory ? nil : image)
    }
}
