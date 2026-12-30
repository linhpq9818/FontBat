import Foundation

struct ThemeLibrary: Codable, Sendable {
    var custom: [KeyboardTheme] = []
    var preferences = KeyboardPreferences()
}

protocol ThemeRepository: Sendable {
    func load() async throws -> (library: ThemeLibrary, synced: Bool)
    func save(_ library: ThemeLibrary) async throws -> Bool
}
