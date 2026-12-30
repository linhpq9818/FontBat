import Combine
import UIKit

@MainActor
final class PersonalModel: ObservableObject {
    private let repository: any PersonalRepository
    @Published private(set) var library = PersonalLibrary()
    @Published private(set) var ready = false
    @Published private(set) var busy = false
    @Published private(set) var synced = false
    @Published private(set) var battery: BatteryReading?
    @Published var error: String?
    @Published var widgetCategory = "All"
    @Published var themeCategory: CollectionStyle?
    @Published var size = WidgetSize.small
    @Published var savedOnly = false

    init(repository: any PersonalRepository) { self.repository = repository }

    func load() async {
        guard !busy, !ready else { return }
        busy = true
        defer { busy = false }
        do {
            let result = try await repository.load()
            library = result.library
            synced = result.synced
            ready = true
        } catch { self.error = error.localizedDescription }
    }

    func refreshBattery(preview: Bool = false) async {
        let hasWidget = library.widgets.contains { $0.template == .battery }
        guard preview || hasWidget else { return }
        let device = UIDevice.current
        let wasEnabled = device.isBatteryMonitoringEnabled
        device.isBatteryMonitoringEnabled = true
        let level = device.batteryLevel
        device.isBatteryMonitoringEnabled = wasEnabled
        guard level >= 0 else { return }
        let reading = BatteryReading(percent: Int((level * 100).rounded()), recorded: .now)
        if battery?.percent != reading.percent || (battery?.recorded.timeIntervalSinceNow ?? -60) <= -60 {
            battery = reading
        }
        guard hasWidget, !preview else { return }
        do { try await repository.publishBattery(reading) } catch { synced = false }
    }

    private let templateDesigns = Dictionary(
        uniqueKeysWithValues: WidgetTemplate.allCases.map {
            ($0, WidgetDesign(template: $0))
        })

    func previewDesign(for template: WidgetTemplate) -> WidgetDesign {
        var design = templateDesigns[template] ?? WidgetDesign(template: template)
        design.size = size
        return design
    }

    var templates: [WidgetTemplate] {
        WidgetTemplate.allCases.filter {
            $0.sizes.contains(size) && (widgetCategory == "All" || $0.category == widgetCategory)
        }
    }

    var selectedTheme: Theme? {
        guard let selected = library.selected else { return nil }
        return library.themes.first { $0.id == selected } ?? Theme.catalog.first { $0.id == selected }
    }

    var themes: [Theme] {
        (library.themes + (savedOnly ? [] : Theme.catalog)).filter {
            themeCategory == nil || $0.category == themeCategory
        }
    }

    func saveWidget(_ design: WidgetDesign, completion: @escaping @MainActor () -> Void) {
        var updated = library
        updated.widgets.removeAll { $0.id == design.id }
        updated.widgets.insert(design, at: 0)
        persist(updated) {
            completion()
            if design.template == .battery { Task { await self.refreshBattery() } }
        }
    }

    func deleteWidget(_ design: WidgetDesign) {
        var updated = library
        updated.widgets.removeAll { $0.id == design.id }
        persist(updated)
    }

    func saveTheme(_ theme: Theme, completion: @escaping @MainActor () -> Void) {
        var updated = library
        updated.themes.removeAll { $0.id == theme.id }
        updated.themes.insert(theme, at: 0)
        updated.progress[theme.id] = nil
        persist(updated, completion: completion)
    }

    func select(_ theme: Theme) {
        guard library.selected != theme.id else { return }
        var updated = library
        updated.selected = theme.id
        persist(updated)
    }

    func deleteTheme(_ theme: Theme) {
        var updated = library
        updated.themes.removeAll { $0.id == theme.id }
        updated.progress[theme.id] = nil
        if updated.selected == theme.id { updated.selected = nil }
        persist(updated)
    }

    func confirm(_ theme: Theme, _ field: WritableKeyPath<ThemeProgress, Bool>, value: Bool) {
        var updated = library
        updated.progress[theme.id, default: ThemeProgress()][keyPath: field] = value
        persist(updated)
    }

    func publishWidgets(_ theme: Theme) {
        var updated = library
        for widget in theme.widgets {
            updated.widgets.removeAll { $0.id == widget.id }
            updated.widgets.insert(widget, at: 0)
        }
        persist(updated) {
            if theme.widgets.contains(where: { $0.template == .battery }) {
                Task { await self.refreshBattery() }
            }
        }
    }

    private func persist(_ updated: PersonalLibrary, completion: (@MainActor () -> Void)? = nil) {
        guard ready, !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                synced = try await repository.save(updated)
                library = updated
                completion?()
            } catch { self.error = error.localizedDescription }
        }
    }
}
