import SwiftUI

struct CollectionFilter: View {
    @Binding var selected: CollectionStyle?
    var body: some View {
        CategoryBar(values: [nil] + CollectionStyle.allCases.map(Optional.some), selected: $selected) {
            $0?.rawValue ?? "All"
        }
    }
}

struct WallpaperView: View {
    @ObservedObject var model: ArtworkModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                CollectionFilter(selected: $model.wallpaperCategory)
                let items = Artwork.wallpapers.filter {
                    model.wallpaperCategory == nil || model.wallpaperCategory == $0.category
                }
                EditorialHeader(title: "Wallpapers", subtitle: "\(items.count) designs")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 20) {
                    ForEach(items) { style in
                        NavigationLink(value: AppRoute.wallpaper(style)) {
                            VStack(alignment: .leading, spacing: 8) {
                                ArtworkImage(store: model.store, name: style.wallpaper)
                                    .aspectRatio(style.aspectRatio, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: Design.radiusLG))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: Design.radiusLG)
                                            .strokeBorder(Design.hairline, lineWidth: 0.8)
                                    )
                                Text(style.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Design.pureWhite)
                                Text(style.category.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(Design.titanium)
                            }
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
        .navigationTitle("Wallpapers")
        .navigationBarTitleDisplayMode(.inline)
    }
}

@MainActor
private final class WallpaperEditor: ObservableObject {
    @Published var crop = WallpaperCrop()
    @Published var screen = "Lock Screen"
}

struct WallpaperDetail: View {
    let style: Artwork
    let model: ArtworkModel
    let coordinator: AppCoordinator
    @StateObject private var editor = WallpaperEditor()

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Picker("Preview", selection: $editor.screen) {
                    Text("Lock Screen").tag("Lock Screen")
                    Text("Home Screen").tag("Home Screen")
                }
                .pickerStyle(.segmented)

                ArtworkImage(store: model.store, name: style.wallpaper, pixels: nil, crop: editor.crop)
                    .aspectRatio(editor.crop.original ? style.aspectRatio : editor.crop.ratio, contentMode: .fit)
                    .frame(maxHeight: 420)
                    .overlay(alignment: .top) {
                        if editor.screen == "Lock Screen" {
                            VStack {
                                Text(Date.now, format: .dateTime.weekday().month().day()).font(.caption)
                                Text(Date.now, style: .time).font(.title.bold())
                            }
                            .foregroundStyle(.white)
                            .shadow(radius: 4)
                            .padding(.top, 24)
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                                ForEach(style.previewPack.glyphs.prefix(8)) { glyph in
                                    ArtworkImage(store: model.store, name: style.previewPack.icon(glyph), pixels: 120)
                                        .aspectRatio(1, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                            .padding(16)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Design.radiusLG))
                    .overlay(
                        RoundedRectangle(cornerRadius: Design.radiusLG)
                            .strokeBorder(Design.hairline, lineWidth: 0.8)
                    )

                Picker("Crop", selection: $editor.crop.original) {
                    Text("Original").tag(true)
                    Text("Crop").tag(false)
                }
                .pickerStyle(.segmented)

                if !editor.crop.original {
                    VStack(spacing: 12) {
                        Picker("Ratio", selection: $editor.crop.ratio) {
                            Text("1:2").tag(0.5)
                            Text("9:16").tag(9.0 / 16)
                            Text("3:4").tag(0.75)
                        }
                        .pickerStyle(.segmented)
                        LabeledContent("Zoom") { Slider(value: $editor.crop.zoom, in: 1...4).tint(Design.polishedSilver) }
                            .font(.subheadline)
                            .foregroundStyle(Design.liquidChrome)
                        LabeledContent("Horizontal") { Slider(value: $editor.crop.horizontal, in: -1...1).tint(Design.polishedSilver) }
                            .font(.subheadline)
                            .foregroundStyle(Design.liquidChrome)
                        LabeledContent("Vertical") { Slider(value: $editor.crop.vertical, in: -1...1).tint(Design.polishedSilver) }
                            .font(.subheadline)
                            .foregroundStyle(Design.liquidChrome)
                    }
                    .padding(16)
                    .chromeCard(cornerRadius: Design.radiusMD)
                }

                ExportButtons(
                    names: [style.wallpaper], crop: editor.crop, model: model, coordinator: coordinator)

                Text(
                    "In Settings → Wallpaper, tap Add New Wallpaper, choose Photos and select your saved image. Adjust the crop, tap Add, then choose a wallpaper pair or customize the Home Screen."
                )
                .font(.subheadline)
                .foregroundStyle(Design.titanium)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .navigationTitle(style.isLegacy ? style.title : "\(style.category.rawValue) · \(style.title)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
