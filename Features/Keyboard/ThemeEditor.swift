import Combine
import PhotosUI
import SwiftUI

@MainActor
private final class Draft: ObservableObject {
    @Published var theme: KeyboardTheme
    @Published var photo: PhotosPickerItem?
    @Published var loading = false
    @Published var style: TextStyle

    init(theme: KeyboardTheme, style: TextStyle) {
        self.theme = theme
        self.style = style
    }
}

struct ThemeEditor: View {
    @StateObject private var draft: Draft

    init(theme: KeyboardTheme, model: KeyboardModel, store: ArtworkStore) {
        self.store = store
        _draft = StateObject(wrappedValue: Draft(theme: theme, style: model.library.preferences.style))
        self.model = model
    }
    let store: ArtworkStore
    @ObservedObject var model: KeyboardModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    KeyboardPreview(preferences: KeyboardPreferences(theme: draft.theme, style: draft.style))
                    { draft.style = $0 }
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                }
                .listRowBackground(Color.clear)
                Section("Background") {
                    TextField(
                        "Theme name",
                        text: Binding(get: { draft.theme.name ?? "" }, set: { draft.theme.name = $0 }))
                    ColorPicker("Color", selection: $draft.theme.background.tint, supportsOpacity: false)
                    if draft.theme.image == nil {
                        Toggle(
                            "Gradient",
                            isOn: Binding(
                                get: { draft.theme.gradientEnd != nil },
                                set: { draft.theme.gradientEnd = $0 ? draft.theme.special : nil }))
                        if draft.theme.gradientEnd != nil {
                            ColorPicker(
                                "Gradient end",
                                selection: Binding(
                                    get: { draft.theme.gradientEnd?.tint ?? draft.theme.special.tint },
                                    set: { draft.theme.gradientEnd?.tint = $0 }),
                                supportsOpacity: false)
                        }
                    }
                    PhotosPicker(selection: $draft.photo, matching: .images) {
                        Label("Choose photo", systemImage: "photo")
                    }
                    if draft.loading { ProgressView() }
                    if draft.theme.image != nil {
                        Button("Remove photo", role: .destructive) {
                            draft.photo = nil
                            draft.theme.image = nil
                        }
                    }
                }
                .listRowBackground(Design.surface)
                Section("Keys") {
                    ColorPicker("Key color", selection: $draft.theme.key.tint, supportsOpacity: false)
                    VStack(alignment: .leading) {
                        LabeledContent(
                            "Key Opacity",
                            value: draft.theme.keyOpacity.formatted(.percent.precision(.fractionLength(0))))
                        Slider(value: $draft.theme.keyOpacity, in: 0...1, step: 0.01)
                            .accessibilityLabel("Key Opacity")
                            .accessibilityValue(
                                draft.theme.keyOpacity.formatted(.percent.precision(.fractionLength(0))))
                    }
                    ColorPicker("Text color", selection: $draft.theme.text.tint, supportsOpacity: false)
                    ColorPicker("Special keys", selection: $draft.theme.special.tint, supportsOpacity: false)
                    ColorPicker(
                        "Special key text", selection: $draft.theme.specialText.tint, supportsOpacity: false)
                    Picker("Typeface", selection: $draft.theme.face) {
                        ForEach(KeyboardTheme.Face.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    LabeledContent("Corner radius") {
                        Slider(value: $draft.theme.radius, in: 0...18, step: 1)
                    }
                    LabeledContent("Border") {
                        Slider(value: $draft.theme.border, in: 0...3, step: 0.5)
                    }
                    Toggle("Dark appearance", isOn: $draft.theme.darkAppearance)
                }
                .listRowBackground(Design.surface)
            }
            .scrollContentBackground(.hidden)
            .chromeScreenBackground()
            .navigationTitle("Theme editor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Design.titanium)
                        .disabled(model.busy)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { model.save(draft.theme) { dismiss() } }
                        .fontWeight(.semibold)
                        .foregroundStyle(Design.pureWhite)
                        .disabled(
                            draft.loading || model.busy
                                || (draft.theme.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                                    .isEmpty
                        )
                }
            }
            .interactiveDismissDisabled(model.busy)
            .task(id: draft.photo) {
                guard let photo = draft.photo else {
                    draft.loading = false
                    return
                }
                draft.loading = true
                defer { if !Task.isCancelled { draft.loading = false } }
                do {
                    guard let data = try await photo.loadTransferable(type: Data.self) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let image = try await store.thumbnailData(data, pixels: 1024, quality: 0.8)
                    if !Task.isCancelled { draft.theme.image = image }
                } catch {
                    if !Task.isCancelled {
                        model.error = "This photo could not be imported."
                        self.draft.photo = nil
                    }
                }
            }
            .themeError(model)
        }
    }

}
