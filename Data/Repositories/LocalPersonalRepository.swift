import Foundation
import WidgetKit

actor LocalPersonalRepository: PersonalRepository {
    private let shared: SharedStorage
    private let file = LibraryFile<PersonalLibrary>(name: "personalization.json")
    private var published: [String: WidgetDesign] = [:]
    private var publishedIDs: Set<String>?
    private var lastBattery: BatteryReading?

    init(shared: SharedStorage) { self.shared = shared }

    func load() throws -> (library: PersonalLibrary, synced: Bool) {
        let library = try file.read() ?? PersonalLibrary()
        return (library, synchronize(library.widgets))
    }

    func save(_ library: PersonalLibrary) throws -> Bool {
        try file.save(library)
        return synchronize(library.widgets)
    }

    func publishBattery(_ reading: BatteryReading) throws {
        if let lastBattery, lastBattery.percent == reading.percent,
            reading.recorded.timeIntervalSince(lastBattery.recorded) < 60
        {
            return
        }
        if try shared.publish(reading, to: BatteryReading.file) {
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetDesign.kind)
        }
        lastBattery = reading
    }

    private func synchronize(_ widgets: [WidgetDesign]) -> Bool {
        let current = Set(widgets.map(\.id))
        let changed = widgets.filter { published[$0.id] != $0 }
        if changed.isEmpty, publishedIDs == current { return true }
        let index: [WidgetReference]? = shared.read(WidgetDesign.indexFile)
        let previous = Set(index?.map(\.id) ?? [])
        do {
            var needsReload = false
            for widget in changed {
                if try shared.publish(widget, to: widget.file) { needsReload = true }
            }
            if try shared.publish(widgets.map(WidgetReference.init), to: WidgetDesign.indexFile) {
                needsReload = true
            }
            for id in previous.subtracting(current) { shared.remove("widget-" + id + ".json") }
            published = Dictionary(uniqueKeysWithValues: widgets.map { ($0.id, $0) })
            publishedIDs = current
            if needsReload { WidgetCenter.shared.reloadTimelines(ofKind: WidgetDesign.kind) }
            return true
        } catch {
            publishedIDs = nil
            published.removeAll()
            return false
        }
    }
}
