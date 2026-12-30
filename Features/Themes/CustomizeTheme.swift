import Combine
import SwiftUI

@MainActor
final class ThemeDraft: ObservableObject {
    @Published var theme: Theme
    init(_ theme: Theme) { self.theme = theme }

    func update(_ design: WidgetDesign) {
        if let index = theme.widgets.firstIndex(where: { $0.id == design.id }) {
            theme.widgets[index] = design
        } else {
            theme.widgets.append(design)
        }
    }

    func applyPalette() {
        for i in theme.widgets.indices {
            theme.widgets[i].background = theme.palette.background
            theme.widgets[i].gradient = theme.palette.accent
            theme.widgets[i].text = theme.palette.ink
        }
    }
}

struct CustomizeTheme: View {
    @StateObject private var draft: ThemeDraft
    @ObservedObject var model: PersonalModel
    @ObservedObject var keyboard: KeyboardModel
    let coordinator: AppCoordinator

    init(theme: Theme, model: PersonalModel, keyboard: KeyboardModel, coordinator: AppCoordinator) {
        let original = model.library.themes.contains { $0.id == theme.id } ? theme : theme.copy()
        _draft = StateObject(wrappedValue: ThemeDraft(original))
        self.model = model
        self.keyboard = keyboard
        self.coordinator = coordinator
    }

    var body: some View {
        Form {
            Section("Theme") {
                TextField("Name", text: $draft.theme.name)
                Picker("Category", selection: $draft.theme.category) {
                    ForEach(CollectionStyle.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Wallpaper", selection: $draft.theme.wallpaper) {
                    ForEach(Artwork.wallpapers) { wallpaper in
                        Text("\(wallpaper.category.rawValue) · \(wallpaper.title)").tag(wallpaper)
                    }
                }
                Picker("Icon pack", selection: $draft.theme.pack) {
                    ForEach(Artwork.packs) { Text($0.title).tag($0) }
                }
                Picker("Keyboard", selection: $draft.theme.keyboard) {
                    ForEach(KeyboardTheme.bundled + keyboard.library.custom) { theme in
                        Text(theme.name ?? theme.id).tag(theme)
                    }
                }
                Picker("Font style", selection: $draft.theme.font) {
                    ForEach(TextStyle.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            .listRowBackground(Design.surface)
            Section("Palette") {
                ColorPicker(
                    "Background", selection: $draft.theme.palette.background.tint, supportsOpacity: false)
                ColorPicker("Accent", selection: $draft.theme.palette.accent.tint, supportsOpacity: false)
                ColorPicker("Text", selection: $draft.theme.palette.ink.tint, supportsOpacity: false)
                Button("Apply palette to widgets") { draft.applyPalette() }
            }
            .listRowBackground(Design.surface)
            Section("Widgets") {
                ForEach(draft.theme.widgets) { widget in
                    Button(widget.label) { coordinator.sheet = .widget(widget, draft) }
                }.onDelete { draft.theme.widgets.remove(atOffsets: $0) }
                Button("Add widget") { coordinator.sheet = .widget(WidgetDesign(template: .date), draft) }
            }
            .listRowBackground(Design.surface)
        }
        .scrollContentBackground(.hidden)
        .chromeScreenBackground()
        .navigationTitle("Customize")
        .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Save") {
                    let theme = draft.theme
                    model.saveTheme(theme) {
                        coordinator.showSavedTheme(theme)
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(Design.pureWhite)
                .disabled(
                    model.busy || draft.theme.widgets.isEmpty
                        || draft.theme.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .personalError(model)
    }
}
