import Foundation

actor LocalThemeRepository: ThemeRepository {
    private let shared: SharedStorage
    private let file = LibraryFile<ThemeLibrary>(name: "themes.json")

    init(shared: SharedStorage) {
        self.shared = shared
    }

    func load() throws -> (library: ThemeLibrary, synced: Bool) {
        let library = try file.read() ?? ThemeLibrary()
        return (library, publish(library.preferences))
    }

    func save(_ library: ThemeLibrary) throws -> Bool {
        try file.save(library)
        return publish(library.preferences)
    }

    private func publish(_ preferences: KeyboardPreferences) -> Bool {
        do {
            try shared.publish(preferences, to: SharedStorage.keyboardFile)
            return true
        } catch {
            return false
        }
    }
}
