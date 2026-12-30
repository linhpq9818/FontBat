import Combine
import Foundation

@MainActor
final class KeyboardModel: ObservableObject {
    private let repository: any ThemeRepository
    @Published private(set) var library = ThemeLibrary()
    @Published private(set) var ready = false
    @Published private(set) var busy = false
    @Published var deleting: KeyboardTheme?
    @Published var error: String?
    @Published var synced: Bool?
    @Published var category: KeyboardTheme.Category?

    init(repository: any ThemeRepository) {
        self.repository = repository
    }

    var themes: [KeyboardTheme] {
        (library.custom + KeyboardTheme.bundled).filter { category == nil || category == $0.category }
    }

    func load() async {
        guard !busy, !ready else { return }
        busy = true
        defer { busy = false }
        do {
            let result = try await repository.load()
            library = result.library
            synced = result.synced
            ready = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    func apply(_ theme: KeyboardTheme) {
        guard theme != library.preferences.theme || synced == false else { return }
        var updated = library
        updated.preferences.theme = theme
        persist(updated)
    }

    func choose(_ style: TextStyle) {
        guard style != library.preferences.style || synced == false else { return }
        var updated = library
        updated.preferences.style = style
        persist(updated)
    }

    func remove(_ theme: KeyboardTheme) {
        var updated = library
        updated.custom.removeAll { $0.id == theme.id }
        if updated.preferences.theme.id == theme.id {
            updated.preferences.theme = KeyboardTheme.bundled[0]
        }
        persist(updated)
    }

    func save(_ theme: KeyboardTheme, completion: @escaping @MainActor () -> Void) {
        var updated = library
        updated.custom.removeAll { $0.id == theme.id }
        updated.custom.insert(theme, at: 0)
        updated.preferences.theme = theme
        persist(updated, completion: completion)
    }

    private func persist(_ updated: ThemeLibrary, completion: (@MainActor () -> Void)? = nil) {
        guard ready, !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                synced = try await repository.save(updated)
                library = updated
                completion?()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
