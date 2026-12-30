import SwiftUI

struct ThemesView: View {
    @ObservedObject var model: PersonalModel
    let artwork: ArtworkModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Editorial artwork header
                HStack(spacing: 14) {
                    Image("ModuleThemes")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 82)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Theme Gallery")
                            .font(Design.sectionTitle(20, weight: .medium))
                            .foregroundStyle(Design.pureWhite)
                        Text("Coordinated wallpapers, widgets, icons, keyboards, and fonts.")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(Design.plateBackground, in: RoundedRectangle(cornerRadius: Design.radiusMD))
                .overlay(
                    RoundedRectangle(cornerRadius: Design.radiusMD)
                        .strokeBorder(Design.hairline, lineWidth: 0.8)
                )

                Picker("Themes", selection: $model.savedOnly) {
                    Text("Catalog").tag(false)
                    Text("Saved").tag(true)
                }
                .pickerStyle(.segmented)

                CollectionFilter(selected: $model.themeCategory)

                let themes = model.themes
                if !model.ready {
                    if model.busy {
                        ChromeLoadingView(label: "Loading themes")
                    } else {
                        Button("Retry") { Task { await model.load() } }
                            .buttonStyle(ChromePrimaryButtonStyle())
                    }
                } else if themes.isEmpty {
                    ChromeEmptyState(
                        title: model.savedOnly ? "No saved themes" : "No matches",
                        message: model.savedOnly
                            ? "Customize a catalog theme to save your own."
                            : "Choose another category to explore collections."
                    )
                } else {
                    EditorialHeader(title: "Collections", subtitle: "\(themes.count) sets")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 14)], spacing: 22) {
                        ForEach(themes) { theme in
                            NavigationLink(value: AppRoute.theme(theme)) {
                                VStack(alignment: .leading, spacing: 8) {
                                    ThemePreview(theme: theme, store: artwork.store)
                                        .equatable()
                                        .aspectRatio(0.65, contentMode: .fit)
                                    HStack(spacing: 6) {
                                        Text(theme.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Design.pureWhite)
                                            .lineLimit(1)
                                        Spacer()
                                        if model.library.selected == theme.id {
                                            ChromeBadge(text: "Active", prominent: true)
                                        }
                                    }
                                    Text(theme.category.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(Design.titanium)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 70)
        }
        .chromeScreenBackground()
        .navigationTitle("Themes")
        .navigationBarTitleDisplayMode(.inline)
        .personalError(model)
    }
}

struct ThemePreview: View, Equatable {
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.theme == rhs.theme && lhs.store === rhs.store
    }

    let theme: Theme
    let store: ArtworkStore
    private static let labels = Dictionary(
        uniqueKeysWithValues: TextStyle.allCases.map { style in
            (style, ["a", "b", "c", "d"].map { style.transform($0) })
        })

    var body: some View {
        ArtworkImage(store: store, name: theme.wallpaper.wallpaper, pixels: 600)
            .overlay {
                VStack(spacing: 10) {
                    Text(verbatim: theme.font.transform(theme.name))
                        .font(.headline)
                        .foregroundStyle(theme.palette.ink.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(theme.palette.background.tint, in: Capsule())
                    if let widget = theme.widgets.first {
                        WidgetPreview(design: widget, battery: nil, store: store)
                            .equatable()
                            .frame(maxHeight: 110)
                    }
                    HStack(spacing: 6) {
                        ForEach(theme.pack.glyphs.prefix(4)) { glyph in
                            ArtworkImage(store: store, name: theme.pack.icon(glyph), pixels: 128)
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 4) {
                        ForEach(Self.labels[theme.font] ?? [], id: \.self) { letter in
                            Text(verbatim: letter)
                                .font(.callout)
                                .frame(maxWidth: .infinity, minHeight: 26)
                                .foregroundStyle(theme.keyboard.text.tint)
                                .background(
                                    theme.keyboard.key.tint.opacity(theme.keyboard.keyOpacity),
                                    in: RoundedRectangle(cornerRadius: min(theme.keyboard.radius, 6))
                                )
                        }
                    }
                    .padding(6)
                    .background(theme.keyboard.backgroundFill, in: RoundedRectangle(cornerRadius: 9))
                }
                .padding(11)
            }
            .clipShape(RoundedRectangle(cornerRadius: Design.radiusLG))
            .overlay(
                RoundedRectangle(cornerRadius: Design.radiusLG)
                    .strokeBorder(Design.hairline, lineWidth: 0.8)
            )
    }
}
