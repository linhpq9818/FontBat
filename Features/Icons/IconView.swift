import SwiftUI

struct IconView: View {
    @ObservedObject var model: ArtworkModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CollectionFilter(selected: $model.iconCategory)
                let items = Artwork.packs.filter {
                    model.iconCategory == nil || model.iconCategory == $0.category
                }
                EditorialHeader(title: "Icon packs", subtitle: "\(items.count) packs")
                LazyVStack(spacing: 14) {
                    ForEach(items) { style in
                        NavigationLink(value: AppRoute.pack(style)) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text(style.title)
                                        .font(Design.sectionTitle(18, weight: .medium))
                                        .foregroundStyle(Design.pureWhite)
                                    Spacer()
                                    Text(style.category.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(Design.titanium)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Design.polishedSilver)
                                }
                                HStack(spacing: 8) {
                                    ForEach(style.glyphs.prefix(5)) { glyph in
                                        ArtworkImage(store: model.store, name: style.icon(glyph), pixels: 180)
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                            }
                            .padding(14)
                            .chromeCard(cornerRadius: Design.radiusMD)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .navigationTitle("App icons")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink("Setup", value: AppRoute.iconGuide)
                .font(.subheadline)
                .foregroundStyle(Design.polishedSilver)
        }
    }
}

@MainActor
private final class IconSelection: ObservableObject {
    @Published var selected: Set<IconGlyph> = []
    func toggle(_ glyph: IconGlyph) {
        if selected.contains(glyph) { selected.remove(glyph) } else { selected.insert(glyph) }
    }
}

struct PackDetail: View {
    let style: Artwork
    let model: ArtworkModel
    let coordinator: AppCoordinator
    @StateObject private var selection = IconSelection()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    Text("Select icons to export")
                        .font(.subheadline)
                        .foregroundStyle(Design.liquidChrome)
                    Spacer()
                    Button("Select all") { selection.selected = Set(style.glyphs) }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Design.pureWhite)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 12)], spacing: 16) {
                    ForEach(style.glyphs) { glyph in
                        let isSelected = selection.selected.contains(glyph)
                        VStack(spacing: 8) {
                            NavigationLink(value: AppRoute.icon(style, glyph)) {
                                ArtworkImage(store: model.store, name: style.icon(glyph), pixels: 300)
                                    .aspectRatio(1, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 18))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18)
                                            .strokeBorder(
                                                isSelected ? Design.pureWhite : Design.hairline,
                                                lineWidth: isSelected ? 1.8 : 0.8
                                            )
                                    )
                            }
                            Button {
                                selection.toggle(glyph)
                            } label: {
                                Label(
                                    glyph.rawValue,
                                    systemImage: isSelected ? "checkmark.circle.fill" : "circle"
                                )
                                .font(.caption)
                                .foregroundStyle(isSelected ? Design.pureWhite : Design.titanium)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                ExportButtons(
                    names: style.glyphs.filter { selection.selected.contains($0) }.map(style.icon),
                    model: model,
                    coordinator: coordinator
                )
                NavigationLink("Set up Home Screen shortcuts", value: AppRoute.iconGuide)
                    .font(.subheadline)
                    .foregroundStyle(Design.polishedSilver)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .navigationTitle(style.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct IconDetail: View {
    let style: Artwork
    let glyph: IconGlyph
    let model: ArtworkModel
    let coordinator: AppCoordinator

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            ArtworkImage(store: model.store, name: style.icon(glyph), pixels: nil)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 256)
                .clipShape(RoundedRectangle(cornerRadius: 52))
                .overlay(
                    RoundedRectangle(cornerRadius: 52)
                        .strokeBorder(Design.hairline, lineWidth: 0.9)
                )
            ExportButtons(names: [style.icon(glyph)], model: model, coordinator: coordinator)
            NavigationLink("Shortcuts setup", value: AppRoute.iconGuide)
                .font(.subheadline)
                .foregroundStyle(Design.polishedSilver)
            Spacer(minLength: 0)
        }
        .padding()
        .chromeScreenBackground()
        .navigationTitle(glyph.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct IconGuide: View {
    var body: some View {
        List {
            Section("Shortcuts workflow") {
                Text("Save the icon you want to Photos.")
                Text(
                    "In Shortcuts, tap + and add the Open App action. Tap App and select the app you want to open."
                )
                Text(
                    "Open the shortcut’s details and choose Add to Home Screen. Tap its icon, choose a photo and select your saved image."
                )
                Text("Enter a name and tap Add. Repeat for each shortcut.")
                Text(
                    "Each shortcut opens the chosen app. The original icon stays in the App Library. You can remove it from the Home Screen using Remove App → Remove from Home Screen."
                )
                .foregroundStyle(Design.titanium)
            }
            .listRowBackground(Design.surface)
        }
        .scrollContentBackground(.hidden)
        .chromeScreenBackground()
        .navigationTitle("Custom shortcuts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
