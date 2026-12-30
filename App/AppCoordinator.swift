import Combine
import SwiftUI

enum AppRoute: Hashable {
    case guide, widgetGuide, iconGuide, widgets, wallpapers, icons
    case wallpaper(Artwork)
    case pack(Artwork)
    case icon(Artwork, IconGlyph)
    case theme(Theme)
    case customize(Theme)
}

enum AppSheet: Identifiable {
    case share(String)
    case files([URL])
    case widget(WidgetDesign, ThemeDraft?)
    case editor(KeyboardTheme)

    var id: String {
        switch self {
        case .share: "share"
        case .files: "files"
        case .widget: "widget"
        case .editor: "editor"
        }
    }
}

@MainActor
final class AppCoordinator: ObservableObject {
    enum Tab: Hashable { case home, fonts, keyboard, themes, studio }
    @Published var tab: Tab = .home
    final class Path: ObservableObject {
        @Published var routes: [AppRoute] = []
    }
    let homePath = Path()
    let keyboardPath = Path()
    let themePath = Path()
    let studioPath = Path()
    @Published var sheet: AppSheet?

    func show(_ tab: Tab) {
        homePath.routes.removeAll()
        keyboardPath.routes.removeAll()
        self.tab = tab
    }

    func showSavedTheme(_ theme: Theme) {
        if tab == .home {
            homePath.routes = [.theme(theme)]
        } else if tab == .studio {
            studioPath.routes = [.theme(theme)]
        } else {
            themePath.routes = [.theme(theme)]
        }
    }

    func edit(_ theme: KeyboardTheme, copy: Bool = false) {
        var draft = theme
        if copy || theme.category != .custom {
            draft.id = UUID().uuidString
            draft.name = (theme.name ?? theme.id) + " Copy"
            draft.category = .custom
        }
        sheet = .editor(draft)
    }
}
