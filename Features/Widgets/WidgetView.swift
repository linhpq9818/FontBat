import SwiftUI

struct StudioView: View {
    @ObservedObject var personal: PersonalModel
    @ObservedObject var keyboard: KeyboardModel
    let fonts: FontsModel
    let artwork: ArtworkModel
    let coordinator: AppCoordinator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if let theme = personal.selectedTheme {
                    VStack(alignment: .leading, spacing: 12) {
                        EditorialHeader(title: "Active theme", subtitle: theme.category.rawValue)
                        NavigationLink(value: AppRoute.theme(theme)) {
                            HStack(spacing: 16) {
                                ThemePreview(theme: theme, store: artwork.store)
                                    .equatable()
                                    .frame(width: 88, height: 132)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(theme.name)
                                        .font(Design.sectionTitle(20, weight: .medium))
                                        .foregroundStyle(Design.pureWhite)
                                    Text("Font: \(theme.font.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(Design.liquidChrome)
                                    Text("Keyboard: \(theme.keyboard.name ?? theme.keyboard.id)")
                                        .font(.caption)
                                        .foregroundStyle(Design.titanium)
                                    Spacer(minLength: 0)
                                    ChromeBadge(text: "Open setup", prominent: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(14)
                            .chromeCard(cornerRadius: Design.radiusMD)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Saved Fonts / Default Style
                VStack(alignment: .leading, spacing: 12) {
                    EditorialHeader(title: "Saved fonts", subtitle: keyboard.library.preferences.style.rawValue)
                    Button {
                        coordinator.show(.fonts)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: keyboard.library.preferences.style.transform("FontBat 123"))
                                    .font(.title3)
                                    .foregroundStyle(Design.pureWhite)
                                Text("Default keyboard style")
                                    .font(.caption)
                                    .foregroundStyle(Design.titanium)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .foregroundStyle(Design.polishedSilver)
                        }
                        .padding(16)
                        .chromeCard(cornerRadius: Design.radiusMD)
                    }
                    .buttonStyle(.plain)
                }

                // Custom Keyboards
                VStack(alignment: .leading, spacing: 12) {
                    EditorialHeader(title: "Custom keyboards", subtitle: "\(keyboard.library.custom.count) saved")
                    if keyboard.library.custom.isEmpty {
                        ChromeEmptyState(
                            title: "No custom keyboards",
                            message: "Create a keyboard theme with any color, gradient, or photo."
                        )
                        Button("Create keyboard theme") {
                            coordinator.edit(keyboard.library.preferences.theme, copy: true)
                        }
                        .buttonStyle(ChromePrimaryButtonStyle(compact: true))
                        .disabled(!keyboard.ready || keyboard.busy)
                    } else {
                        ScrollView(.horizontal) {
                            HStack(spacing: 12) {
                                ForEach(keyboard.library.custom) { theme in
                                    Button {
                                        coordinator.edit(theme)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(theme.backgroundFill)
                                                .frame(width: 146, height: 68)
                                                .overlay {
                                                    HStack(spacing: 4) {
                                                        ForEach(["a", "b", "c"], id: \.self) { ch in
                                                            Text(ch)
                                                                .font(.caption.weight(.semibold))
                                                                .frame(width: 28, height: 28)
                                                                .foregroundStyle(Color(theme.text.color))
                                                                .background(
                                                                    Color(theme.key.color).opacity(theme.keyOpacity),
                                                                    in: RoundedRectangle(cornerRadius: min(theme.radius, 6))
                                                                )
                                                        }
                                                    }
                                                }
                                            Text(theme.name ?? theme.id)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(Design.pureWhite)
                                                .lineLimit(1)
                                        }
                                        .padding(10)
                                        .chromeCard(cornerRadius: Design.radiusMD)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }

                // Widgets
                VStack(alignment: .leading, spacing: 12) {
                    EditorialHeader(title: "Widgets", subtitle: "\(personal.library.widgets.count) saved")
                    if !personal.library.widgets.isEmpty {
                        ScrollView(.horizontal) {
                            LazyHStack(alignment: .top, spacing: 14) {
                                ForEach(personal.library.widgets) { design in
                                    Button {
                                        coordinator.sheet = .widget(design, nil)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            WidgetPreview(
                                                design: design,
                                                battery: design.template == .battery ? personal.battery : nil,
                                                store: artwork.store
                                            )
                                            .equatable()
                                            Text(design.label)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(Design.pureWhite)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 158)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    NavigationLink(value: AppRoute.widgets) {
                        studioRow(
                            "Widgets gallery",
                            subtitle: "\(WidgetTemplate.allCases.count) templates",
                            imageName: "ModuleWidgets"
                        )
                    }
                    .buttonStyle(.plain)
                }

                // Themes, Wallpapers & App Icons
                VStack(alignment: .leading, spacing: 12) {
                    EditorialHeader(title: "Archive", subtitle: "Your assets")
                    if !personal.library.themes.isEmpty {
                        ForEach(personal.library.themes) { theme in
                            NavigationLink(value: AppRoute.theme(theme)) {
                                studioRow(theme.name, subtitle: "Saved theme", imageName: "ModuleThemes")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    NavigationLink(value: AppRoute.wallpapers) {
                        studioRow(
                            "Wallpapers",
                            subtitle: "\(Artwork.wallpapers.count) designs",
                            imageName: "ModuleWallpapers"
                        )
                    }
                    .buttonStyle(.plain)
                    NavigationLink(value: AppRoute.icons) {
                        studioRow(
                            "App icons",
                            subtitle: "\(Artwork.packs.count) packs",
                            imageName: "ModuleIcons"
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 70)
        }
        .chromeScreenBackground()
        .navigationTitle("My Studio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.guide) {
                    Image(systemName: "gearshape")
                        .foregroundStyle(Design.polishedSilver)
                }
                .accessibilityLabel("Keyboard setup")
            }
        }
        .personalError(personal)
        .themeError(keyboard)
    }

    private func studioRow(_ title: String, subtitle: String, imageName: String) -> some View {
        HStack(spacing: 14) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
                .padding(4)
                .background(Design.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Design.pureWhite)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Design.titanium)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Design.titanium)
        }
        .padding(12)
        .chromeCard(cornerRadius: Design.radiusMD)
    }
}

struct WidgetPreview: View, Equatable {
    let design: WidgetDesign
    let battery: BatteryReading?
    let store: ArtworkStore
    @StateObject private var photo = PreviewPhoto()

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs.store === rhs.store, lhs.battery == rhs.battery else { return false }
        var left = lhs.design
        var right = rhs.design
        left.name = ""
        right.name = ""
        return left == right
    }

    private class PreviewPhoto: ObservableObject {
        @Published var image: UIImage?
    }

    var body: some View {
        Group {
            switch design.template {
            case .digital, .analog, .calendar, .date, .countdown:
                TimelineView(.everyMinute) { context in artwork(at: context.date) }
            case .photo, .text, .quote, .battery:
                artwork(at: .now)
            }
        }
        .task(id: design.size.accessory ? nil : design.image) {
            guard let data = design.image, !design.size.accessory else {
                if photo.image != nil { photo.image = nil }
                return
            }
            let result = try? await store.widgetImage(data)
            if !Task.isCancelled, photo.image !== result { photo.image = result }
        }
    }

    private func artwork(at date: Date) -> some View {
        let view = WidgetArtwork(
            design: design, size: design.size, date: date, battery: battery, image: photo.image)
        return view.background { view.background }
            .aspectRatio(design.size.ratio, contentMode: .fit)
            .frame(maxWidth: design.size == .small ? 170 : design.size == .circle ? 78 : 360)
            .background(design.size.accessory ? Color.gray.opacity(0.3) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: design.size.accessory ? 12 : 20))
    }
}

struct WidgetView: View {
    @ObservedObject var model: PersonalModel
    let coordinator: AppCoordinator
    let store: ArtworkStore
    @State private var presetCollection = "All"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !model.ready {
                    if model.busy {
                        ChromeLoadingView(label: "Loading widgets")
                    } else {
                        Button("Retry") { Task { await model.load() } }
                            .buttonStyle(ChromePrimaryButtonStyle())
                    }
                } else {
                    if !model.synced {
                        ChromeBanner(
                            text: "Saved locally. The widget needs a shared App Group.",
                            systemImage: "exclamationmark.circle"
                        )
                    }
                    if !model.library.widgets.isEmpty {
                        EditorialHeader(title: "Saved designs", subtitle: "\(model.library.widgets.count)")
                        ScrollView(.horizontal) {
                            LazyHStack(alignment: .top, spacing: 14) {
                                ForEach(model.library.widgets) { design in
                                    VStack(alignment: .leading, spacing: 6) {
                                        Button {
                                            coordinator.sheet = .widget(design, nil)
                                        } label: {
                                            WidgetPreview(
                                                design: design,
                                                battery: design.template == .battery ? model.battery : nil,
                                                store: store
                                            ).equatable()
                                        }
                                        .buttonStyle(.plain)
                                        HStack {
                                            Text(design.label)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(Design.pureWhite)
                                                .lineLimit(1)
                                            Spacer()
                                            Menu {
                                                Button("Edit") { coordinator.sheet = .widget(design, nil) }
                                                Button("Delete", role: .destructive) {
                                                    model.deleteWidget(design)
                                                }
                                            } label: {
                                                Image(systemName: "ellipsis")
                                                    .foregroundStyle(Design.polishedSilver)
                                            }
                                        }
                                        Text(design.size.rawValue)
                                            .font(.caption2)
                                            .foregroundStyle(Design.titanium)
                                    }
                                    .frame(width: 176)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }

                    EditorialHeader(
                        title: "Cybersigilism presets",
                        subtitle: "\(WidgetDesign.cybersigilismPresets.count) designs"
                    )
                    CategoryBar(
                        values: ["All"] + CybersigilCollection.allCases.map(\.rawValue),
                        selected: $presetCollection
                    ) { $0 }

                    let presets = WidgetDesign.cybersigilismPresets.filter {
                        presetCollection == "All" || $0.collection == presetCollection
                    }
                    ScrollView(.horizontal) {
                        LazyHStack(alignment: .top, spacing: 14) {
                            ForEach(presets, id: \.design.id) { item in
                                Button {
                                    var copy = item.design
                                    copy.id = UUID().uuidString
                                    coordinator.sheet = .widget(copy, nil)
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        WidgetPreview(
                                            design: item.design,
                                            battery: nil,
                                            store: store
                                        )
                                        .equatable()
                                        .frame(height: 112)
                                        Text(item.design.label)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Design.pureWhite)
                                            .lineLimit(1)
                                        Text(item.collection)
                                            .font(.caption2)
                                            .foregroundStyle(Design.titanium)
                                    }
                                    .frame(width: item.design.size == .medium ? 210 : 124)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)

                    EditorialHeader(title: "Templates", subtitle: model.size.rawValue)
                    HStack {
                        Text("Size")
                            .font(.subheadline)
                            .foregroundStyle(Design.liquidChrome)
                        Spacer()
                        Picker("Size", selection: $model.size) {
                            ForEach(WidgetSize.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .tint(Design.pureWhite)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .chromeCard(cornerRadius: Design.radiusMD)

                    CategoryBar(
                        values: ["All", "Clocks", "Dates", "Personal", "Device"],
                        selected: $model.widgetCategory
                    ) { $0 }

                    let templates = model.templates
                    if templates.isEmpty {
                        ChromeEmptyState(
                            title: "No compatible templates",
                            message: "Choose another size or category to see compatible templates."
                        )
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 14) {
                            ForEach(templates, id: \.self) { template in
                                let design = model.previewDesign(for: template)
                                Button {
                                    coordinator.sheet = .widget(
                                        WidgetDesign(template: template, size: model.size), nil)
                                } label: {
                                    VStack(spacing: 10) {
                                        if template == .text || template == .quote || template == .photo {
                                            Image(
                                                systemName: template == .text
                                                    ? "text.aligncenter"
                                                    : template == .photo ? "photo" : "quote.opening"
                                            )
                                            .font(.largeTitle)
                                            .foregroundStyle(Design.polishedSilver)
                                            .frame(height: 82)
                                        } else {
                                            WidgetPreview(
                                                design: design,
                                                battery: design.template == .battery ? model.battery : nil,
                                                store: store
                                            )
                                            .equatable()
                                            .frame(height: 118)
                                        }
                                        Text(template.rawValue)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Design.pureWhite)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(12)
                                    .chromeCard(cornerRadius: Design.radiusMD)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .disabled(model.busy)
        .navigationTitle("Widgets")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink("Setup", value: AppRoute.widgetGuide)
                .font(.subheadline)
                .foregroundStyle(Design.polishedSilver)
        }
        .personalError(model)
    }
}

extension View {
    func personalError(_ model: PersonalModel) -> some View {
        alert(
            "Personalization",
            isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })
        ) {
            Button("OK") { model.error = nil }
        } message: {
            Text(model.error ?? "")
        }
    }
}

struct WidgetGuide: View {
    var body: some View {
        List {
            Section("Home Screen") {
                Text(
                    "Save a design in FontBat. Touch and hold an empty area of the Home Screen, then tap Edit → Add Widget, or + on iOS 17."
                )
                Text(
                    "Search for FontBat, choose the size and tap Add Widget. Touch and hold the widget, choose Edit Widget and select your saved design."
                )
            }
            .listRowBackground(Design.surface)

            Section("Lock Screen") {
                Text(
                    "Touch and hold the Lock Screen, tap Customize and choose Lock Screen. Tap the date or widget area, select FontBat and add a compatible design. Tap the widget to choose your saved design, then tap Done."
                )
                Text("Use a circle, rectangle or inline design. iOS controls colors and backgrounds here.")
                    .foregroundStyle(Design.titanium)
            }
            .listRowBackground(Design.surface)

            Section("Updates") {
                Text(
                    "WidgetKit schedules updates. Clock displays can lag. Battery shows the last reading taken in FontBat. Open the app to refresh it."
                )
            }
            .listRowBackground(Design.surface)
        }
        .scrollContentBackground(.hidden)
        .chromeScreenBackground()
        .navigationTitle("Widget setup")
        .navigationBarTitleDisplayMode(.inline)
    }
}
