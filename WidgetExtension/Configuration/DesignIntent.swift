import AppIntents
import Foundation

struct SavedDesign: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Widget design")
    static let defaultQuery = DesignQuery()
    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct DesignQuery: EntityQuery {
    func suggestedEntities() async throws -> [SavedDesign] {
        let index = await DesignReader.shared.index()
        return index.map { SavedDesign(id: $0.id, name: $0.name + " · " + $0.size.rawValue) }
    }

    func entities(for identifiers: [String]) async throws -> [SavedDesign] {
        let ids = Set(identifiers)
        return try await suggestedEntities().filter { ids.contains($0.id) }
    }
}

struct DesignIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "FontBat design"
    static let description = IntentDescription("Choose a design saved in FontBat.")
    @Parameter(title: "Design") var design: SavedDesign?
}
