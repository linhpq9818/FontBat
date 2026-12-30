import SwiftUI
import UIKit

@MainActor
struct DIContainer {
    let coordinator = AppCoordinator()
    let keyboard = KeyboardModel(repository: LocalThemeRepository(shared: SharedStorage()))
    let fonts = FontsModel()
    let personal = PersonalModel(repository: LocalPersonalRepository(shared: SharedStorage()))
    let artwork = ArtworkModel(store: ArtworkStore())
}

@main
struct FontBatApp: App {
    private let dependencies = DIContainer()
    @Environment(\.scenePhase) private var phase

    init() {
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies, coordinator: dependencies.coordinator)
                .tint(Design.polishedSilver)
                .preferredColorScheme(.dark)
                .task {
                    await dependencies.keyboard.load()
                    await dependencies.personal.load()
                    await dependencies.personal.refreshBattery()
                }
                .onChange(of: phase) { _, value in
                    if value == .active { Task { await dependencies.personal.refreshBattery() } }
                }
        }
    }

    private static func configureAppearance() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(Design.obsidian)
        nav.shadowColor = UIColor(Design.gunmetal.opacity(0.5))
        nav.titleTextAttributes = [
            .foregroundColor: UIColor(Design.pureWhite),
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold),
        ]
        nav.largeTitleTextAttributes = [
            .foregroundColor: UIColor(Design.pureWhite),
            .font: UIFont.systemFont(ofSize: 30, weight: .semibold),
        ]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(Design.polishedSilver)

        // Hide system tab bar chrome because RootView renders ChromeTabBar.
        UITabBar.appearance().isHidden = true
    }
}

struct RootView: View {
    let dependencies: DIContainer
    @ObservedObject var coordinator: AppCoordinator

    init(dependencies: DIContainer, coordinator: AppCoordinator) {
        self.dependencies = dependencies
        self.coordinator = coordinator
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Design.obsidian.ignoresSafeArea()

            TabView(selection: $coordinator.tab) {
                FeatureStack(path: coordinator.homePath) {
                    HomeView(
                        coordinator: coordinator,
                        keyboard: dependencies.keyboard,
                        personal: dependencies.personal,
                        artwork: dependencies.artwork
                    )
                    .navigationDestination(for: AppRoute.self, destination: destination)
                }
                .tag(AppCoordinator.Tab.home)

                NavigationStack {
                    FontsView(model: dependencies.fonts, coordinator: coordinator)
                }
                .tag(AppCoordinator.Tab.fonts)

                FeatureStack(path: coordinator.keyboardPath) {
                    KeyboardView(model: dependencies.keyboard, coordinator: coordinator)
                        .navigationDestination(for: AppRoute.self, destination: destination)
                }
                .tag(AppCoordinator.Tab.keyboard)

                FeatureStack(path: coordinator.themePath) {
                    ThemesView(model: dependencies.personal, artwork: dependencies.artwork)
                        .navigationDestination(for: AppRoute.self, destination: destination)
                }
                .tag(AppCoordinator.Tab.themes)

                FeatureStack(path: coordinator.studioPath) {
                    StudioView(
                        personal: dependencies.personal,
                        keyboard: dependencies.keyboard,
                        fonts: dependencies.fonts,
                        artwork: dependencies.artwork,
                        coordinator: coordinator
                    )
                    .navigationDestination(for: AppRoute.self, destination: destination)
                }
                .tag(AppCoordinator.Tab.studio)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ChromeTabBar(selection: $coordinator.tab)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .background {
            PreferredStyleSync(keyboard: dependencies.keyboard, catalog: dependencies.fonts.catalog)
        }
        .sheet(item: $coordinator.sheet) { sheet in
            Group {
                switch sheet {
                case .share(let text): ShareSheet(items: [text])
                case .files(let urls):
                    ShareSheet(items: urls) { [store = dependencies.artwork.store] in
                        Task { await store.discardCrops(urls) }
                    }
                case .widget(let design, let theme):
                    WidgetEditor(
                        design: design, model: dependencies.personal, store: dependencies.artwork.store,
                        theme: theme)
                case .editor(let theme):
                    ThemeEditor(theme: theme, model: dependencies.keyboard, store: dependencies.artwork.store)
                }
            }
            .tint(Design.polishedSilver)
            .preferredColorScheme(.dark)
        }
    }

    @ViewBuilder private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .guide: InstallationGuide()
        case .widgetGuide: WidgetGuide()
        case .iconGuide: IconGuide()
        case .widgets:
            WidgetView(
                model: dependencies.personal, coordinator: coordinator, store: dependencies.artwork.store)
        case .wallpapers: WallpaperView(model: dependencies.artwork)
        case .icons: IconView(model: dependencies.artwork)
        case .wallpaper(let style):
            WallpaperDetail(style: style, model: dependencies.artwork, coordinator: coordinator)
        case .pack(let style): PackDetail(style: style, model: dependencies.artwork, coordinator: coordinator)
        case .icon(let style, let glyph):
            IconDetail(style: style, glyph: glyph, model: dependencies.artwork, coordinator: coordinator)
        case .theme(let theme):
            ThemeDetail(
                theme: theme, model: dependencies.personal, artwork: dependencies.artwork,
                keyboard: dependencies.keyboard)
        case .customize(let theme):
            CustomizeTheme(
                theme: theme, model: dependencies.personal, keyboard: dependencies.keyboard,
                coordinator: coordinator)
        }
    }
}

private struct FeatureStack<Content: View>: View {
    @ObservedObject var path: AppCoordinator.Path
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationStack(path: $path.routes, root: content)
            .background(Design.obsidian)
    }
}

private struct PreferredStyleSync: View {
    @ObservedObject var keyboard: KeyboardModel
    let catalog: FontsModel.Catalog
    var body: some View {
        Color.clear.onChange(of: keyboard.library.preferences.style, initial: true) { _, style in
            if catalog.preferred != style { catalog.preferred = style }
        }
    }
}
