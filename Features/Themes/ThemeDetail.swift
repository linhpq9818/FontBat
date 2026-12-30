import SwiftUI

struct ThemeDetail: View {
    let theme: Theme
    @ObservedObject var model: PersonalModel
    let artwork: ArtworkModel
    @ObservedObject var keyboard: KeyboardModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var preview = ThemeStylePreview()

    private var progress: ThemeProgress { model.library.progress[theme.id] ?? ThemeProgress() }
    private var saved: Bool { model.library.themes.contains { $0.id == theme.id } }
    private var steps: Int {
        [
            progress.wallpaperConfirmed,
            progress.iconsConfirmed,
            progress.widgetsConfirmed,
            keyboard.ready && keyboard.library.preferences.theme == theme.keyboard,
            keyboard.ready && keyboard.library.preferences.style == theme.font,
        ].filter { $0 }.count
    }
    private var available: Bool {
        theme.widgets.allSatisfy { model.library.widgets.contains($0) } && model.synced
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ThemePreview(theme: theme, store: artwork.store)
                    .equatable()
                    .frame(width: 228, height: 352)
                    .frame(maxWidth: .infinity)

                HStack(spacing: 12) {
                    Button(model.library.selected == theme.id ? "Selected" : "Select theme") {
                        model.select(theme)
                    }
                    .disabled(model.library.selected == theme.id)
                    .buttonStyle(ChromePrimaryButtonStyle())
                    .frame(maxWidth: .infinity)

                    NavigationLink("Customize", value: AppRoute.customize(theme))
                        .buttonStyle(ChromeSecondaryButtonStyle())
                }

                VStack(alignment: .leading, spacing: 8) {
                    EditorialHeader(title: "Theme setup", subtitle: "\(steps) of 5 steps")
                    ProgressView(value: Double(steps), total: 5)
                        .tint(Design.polishedSilver)
                    Text("Save each component and confirm the changes you make in iOS.")
                        .font(.footnote)
                        .foregroundStyle(Design.titanium)
                }

                setupCard("Wallpaper") {
                    NavigationLink(value: AppRoute.wallpaper(theme.wallpaper)) {
                        actionRow("Preview & export \(theme.wallpaper.title)", systemImage: "photo.on.rectangle")
                    }
                    confirmation("I set the wallpaper", field: \.wallpaperConfirmed)
                }

                setupCard("Widgets") {
                    ForEach(theme.widgets) { design in
                        WidgetPreview(
                            design: design,
                            battery: design.template == .battery ? model.battery : nil,
                            store: artwork.store
                        )
                        .equatable()
                        .frame(maxHeight: 185)
                        Text("\(design.label) · \(design.size.rawValue)")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                    }
                    Button(available ? "Designs ready" : "Save widget designs") {
                        model.publishWidgets(theme)
                    }
                    .buttonStyle(ChromePrimaryButtonStyle(compact: true))
                    .disabled(available)

                    if !model.synced {
                        Text("The shared App Group is unavailable. Designs stay in FontBat.")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                    }
                    NavigationLink(value: AppRoute.widgetGuide) {
                        actionRow("Add widgets in iOS", systemImage: "questionmark.circle")
                    }
                    confirmation("I added the widgets", field: \.widgetsConfirmed)
                }

                setupCard("App icons") {
                    NavigationLink(value: AppRoute.pack(theme.pack)) {
                        actionRow("Export \(theme.pack.title) icons", systemImage: "square.grid.3x3")
                    }
                    NavigationLink(value: AppRoute.iconGuide) {
                        actionRow("Shortcuts setup", systemImage: "arrow.up.right")
                    }
                    confirmation("I added the shortcuts", field: \.iconsConfirmed)
                }

                setupCard("Keyboard") {
                    KeyboardPreview(
                        preferences: KeyboardPreferences(
                            theme: theme.keyboard,
                            style: preview.style ?? theme.font
                        )
                    ) { preview.style = $0 }

                    Button(
                        keyboard.ready && keyboard.library.preferences.theme == theme.keyboard
                            ? "Keyboard saved" : "Apply keyboard"
                    ) {
                        keyboard.apply(theme.keyboard)
                    }
                    .buttonStyle(ChromePrimaryButtonStyle(compact: true))
                    .disabled(
                        !keyboard.ready || keyboard.busy
                            || keyboard.library.preferences.theme == theme.keyboard
                    )

                    NavigationLink(value: AppRoute.guide) {
                        actionRow("Enable FontBat in Settings", systemImage: "gearshape")
                    }
                    if keyboard.synced == false {
                        Text("Saved in FontBat. Shared storage unavailable.")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                    }
                }

                setupCard("Font style") {
                    Text(verbatim: theme.font.transform("FontBat 123"))
                        .font(.title2)
                        .foregroundStyle(Design.pureWhite)
                    Button(
                        keyboard.ready && keyboard.library.preferences.style == theme.font
                            ? "Style saved" : "Use \(theme.font.rawValue)"
                    ) {
                        keyboard.choose(theme.font)
                    }
                    .buttonStyle(ChromePrimaryButtonStyle(compact: true))
                    .disabled(
                        !keyboard.ready || keyboard.busy
                            || keyboard.library.preferences.style == theme.font
                    )
                    Text("The selected style appears first in Fonts and becomes the keyboard default.")
                        .font(.caption)
                        .foregroundStyle(Design.titanium)
                }

                if saved {
                    Button(role: .destructive) {
                        model.deleteTheme(theme)
                        dismiss()
                    } label: {
                        Text("Delete saved theme")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Design.destructive)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Design.destructive.opacity(0.08), in: Capsule())
                            .overlay(Capsule().strokeBorder(Design.destructive.opacity(0.35), lineWidth: 0.8))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .disabled(model.busy)
        .navigationTitle(theme.name)
        .navigationBarTitleDisplayMode(.inline)
        .personalError(model)
        .themeError(keyboard)
    }

    private func setupCard<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(Design.sectionTitle(17, weight: .medium))
                .foregroundStyle(Design.pureWhite)
            content()
        }
        .padding(16)
        .chromeCard(cornerRadius: Design.radiusMD)
    }

    private func actionRow(_ title: String, systemImage: String) -> some View {
        HStack {
            Image(systemName: systemImage)
                .font(.subheadline)
                .foregroundStyle(Design.polishedSilver)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Design.pureWhite)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Design.titanium)
        }
        .padding(.vertical, 6)
    }

    private func confirmation(_ title: String, field: WritableKeyPath<ThemeProgress, Bool>) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { progress[keyPath: field] },
                set: { model.confirm(theme, field, value: $0) }
            )
        )
        .font(.subheadline)
        .foregroundStyle(Design.liquidChrome)
        .tint(Design.polishedSilver)
    }
}

@MainActor
private final class ThemeStylePreview: ObservableObject {
    @Published var style: TextStyle?
}
