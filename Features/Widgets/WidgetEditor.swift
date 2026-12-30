import PhotosUI
import SwiftUI

@MainActor
private final class WidgetDraft: ObservableObject {
    @Published var design: WidgetDesign
    @Published var photo: PhotosPickerItem?
    @Published var loading = false
    @Published var error: String?
    init(_ design: WidgetDesign) { self.design = design }
    func choose(_ template: WidgetTemplate) {
        var updated = design
        updated.template = template
        if !template.sizes.contains(updated.size) { updated.size = .small }
        design = updated
    }

    func importPhoto(_ store: ArtworkStore) async {
        guard let photo else {
            loading = false
            return
        }
        loading = true
        defer { if !Task.isCancelled { loading = false } }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let image = try await store.thumbnailData(data, pixels: 900, quality: 0.9)
            if !Task.isCancelled { design.image = image }
        } catch {
            if !Task.isCancelled {
                self.error = error.localizedDescription
                self.photo = nil
            }
        }
    }
}

struct WidgetEditor: View {
    @ObservedObject var model: PersonalModel
    let store: ArtworkStore
    let theme: ThemeDraft?
    @StateObject private var draft: WidgetDraft
    @Environment(\.dismiss) private var dismiss

    init(design: WidgetDesign, model: PersonalModel, store: ArtworkStore, theme: ThemeDraft?) {
        _draft = StateObject(wrappedValue: WidgetDraft(design))
        self.model = model
        self.store = store
        self.theme = theme
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    WidgetPreview(
                        design: draft.design,
                        battery: draft.design.template == .battery ? model.battery : nil, store: store
                    )
                    .equatable()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    TextField("Design name", text: $draft.design.name)
                    Picker("Template", selection: Binding(get: { draft.design.template }, set: draft.choose))
                    {
                        ForEach(WidgetTemplate.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Size", selection: $draft.design.size) {
                        ForEach(draft.design.template.sizes, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                .listRowBackground(Design.surface)
                Section("Content") {
                    switch draft.design.template {
                    case .text, .quote, .photo, .countdown:
                        TextField(
                            draft.design.template == .photo ? "Optional caption" : "Text",
                            text: $draft.design.content, axis: .vertical
                        )
                        .lineLimit(2...6)
                        if draft.design.template == .countdown {
                            DatePicker("Target", selection: $draft.design.deadline)
                        }
                    case .battery:
                        Text(
                            "Battery is a snapshot taken when FontBat opens. The widget displays the reading time."
                        )
                    default:
                        Text("Uses the device’s calendar and local time.")
                    }
                    Picker("Typeface", selection: $draft.design.face) {
                        ForEach(KeyboardTheme.Face.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Alignment", selection: $draft.design.alignment) {
                        ForEach(WidgetDesign.Alignment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                }
                .listRowBackground(Design.surface)
                if !draft.design.size.accessory {
                    Section("Appearance") {
                        ColorPicker("Text", selection: $draft.design.text.tint, supportsOpacity: false)
                        ColorPicker(
                            "Background", selection: $draft.design.background.tint, supportsOpacity: false)
                        Toggle(
                            "Gradient",
                            isOn: Binding(
                                get: { draft.design.gradient != nil },
                                set: { draft.design.gradient = $0 ? RGB(0x9053cb) : nil }))
                        if draft.design.gradient != nil {
                            ColorPicker(
                                "Gradient end",
                                selection: Binding(
                                    get: { draft.design.gradient?.tint ?? .purple },
                                    set: { draft.design.gradient?.tint = $0 }), supportsOpacity: false)
                        }
                        PhotosPicker(selection: $draft.photo, matching: .images) {
                            Label("Choose background photo", systemImage: "photo")
                        }
                        if draft.loading { ProgressView() }
                        if draft.design.image != nil {
                            Button("Remove photo", role: .destructive) {
                                draft.photo = nil
                                draft.design.image = nil
                            }
                        }
                        if draft.design.template == .photo && draft.design.image == nil {
                            Text("Choose a photo to save this design.")
                        }
                    }
                    .listRowBackground(Design.surface)
                } else {
                    Text("Lock Screen colors and backgrounds are determined by iOS.")
                        .listRowBackground(Design.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .chromeScreenBackground()
            .navigationTitle("Widget editor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let theme {
                            theme.update(draft.design)
                            dismiss()
                        } else {
                            model.saveWidget(draft.design) { dismiss() }
                        }
                    }.disabled(!draft.design.valid || draft.loading || model.busy)
                }
            }
            .interactiveDismissDisabled(model.busy)
            .task(id: draft.design.template) {
                if draft.design.template == .battery { await model.refreshBattery(preview: true) }
            }
            .task(id: draft.photo) { await draft.importPhoto(store) }
            .alert(
                "Photo",
                isPresented: Binding(get: { draft.error != nil }, set: { if !$0 { draft.error = nil } })
            ) {
                Button("OK") { draft.error = nil }
            } message: {
                Text(draft.error ?? "")
            }
            .personalError(model)
        }
    }
}
