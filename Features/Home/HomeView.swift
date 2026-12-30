import SwiftUI

struct HomeView: View {
    let coordinator: AppCoordinator
    let keyboard: KeyboardModel
    let personal: PersonalModel
    let artwork: ArtworkModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                heroComposition
                ChromeOrnamentDivider()
                featuredDiscovery
                activeKeyboardSection
                featuredFontsStrip
                curatedThemesSection
                if personal.selectedTheme != nil {
                    SelectedThemeBanner(personal: personal)
                }
                setupLink
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 70)
        }
        .chromeScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }

    // Editorial full-bleed hero featuring the custom FontBat chrome wordmark & Hero01 sculpture
    private var heroComposition: some View {
        VStack(spacing: 14) {
            HStack {
                Image("FontBatSigil")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 36)
                Spacer()
                NavigationLink(value: AppRoute.guide) {
                    Text("Setup")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Design.liquidChrome)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Design.surface, in: Capsule())
                        .overlay(Capsule().strokeBorder(Design.hairline, lineWidth: 0.8))
                }
                .accessibilityLabel("Keyboard setup")
            }

            ZStack {
                Design.heroVignette

                // Signature symmetrical chrome tribal sculpture layered behind the wordmark
                Image("Hero01")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 300)
                    .opacity(0.55)

                VStack(spacing: 16) {
                    Image("FontBatWordmark")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 320)
                        .accessibilityLabel("FontBat")

                    Text("Digital self-expression in liquid chrome.")
                        .font(Design.editorialTitle(15, weight: .regular))
                        .foregroundStyle(Design.polishedSilver)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 12) {
                        Button("Create styled text") {
                            coordinator.show(.fonts)
                        }
                        .buttonStyle(ChromePrimaryButtonStyle(compact: true))

                        Button("Explore themes") {
                            coordinator.show(.themes)
                        }
                        .buttonStyle(ChromeSecondaryButtonStyle(compact: true))
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
            }
            .frame(maxWidth: .infinity, minHeight: 330)
            .clipShape(RoundedRectangle(cornerRadius: Design.radiusLG))
            .overlay(
                RoundedRectangle(cornerRadius: Design.radiusLG)
                    .strokeBorder(Design.hairline, lineWidth: 0.9)
            )
        }
    }

    // Asymmetric editorial module discovery led by original Chrome Cybersigilism sculptures
    private var featuredDiscovery: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialHeader(title: "Studio", subtitle: "Explore")

            // Large featured row: Keyboard + Themes side by side with real module sculptures
            HStack(spacing: 12) {
                Button {
                    coordinator.show(.keyboard)
                } label: {
                    ArtworkTile(
                        imageName: "ModuleKeyboard",
                        title: "Keyboard",
                        subtitle: "Themes & editor",
                        height: 176
                    )
                }
                .buttonStyle(.plain)

                Button {
                    coordinator.show(.themes)
                } label: {
                    ArtworkTile(
                        imageName: "ModuleThemes",
                        title: "Themes",
                        subtitle: "Full setups",
                        height: 176
                    )
                }
                .buttonStyle(.plain)
            }

            // Asymmetric second row: wide Typography card using Hero04
            Button {
                coordinator.show(.fonts)
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Fonts")
                            .font(Design.sectionTitle(22, weight: .medium))
                            .foregroundStyle(Design.pureWhite)
                        Text("\(TextStyle.allCases.count) live Unicode styles")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                        Spacer(minLength: 0)
                        HStack(spacing: 4) {
                            Text("Open lab")
                                .font(.caption.weight(.semibold))
                            Image(systemName: "arrow.up.right")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(Design.polishedSilver)
                    }
                    .padding(16)
                    Spacer(minLength: 0)
                    Image("ModuleFonts")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 132, height: 124)
                        .padding(.trailing, 8)
                }
                .frame(maxWidth: .infinity, minHeight: 136)
                .background(Design.plateBackground, in: RoundedRectangle(cornerRadius: Design.radiusMD))
                .overlay(
                    RoundedRectangle(cornerRadius: Design.radiusMD)
                        .strokeBorder(Design.hairline, lineWidth: 0.8)
                )
            }
            .buttonStyle(.plain)

            // Third row: 3 editorial asset entry points
            HStack(spacing: 10) {
                NavigationLink(value: AppRoute.widgets) {
                    CompactArtworkTile(imageName: "ModuleWidgets", title: "Widgets")
                }
                .buttonStyle(.plain)

                NavigationLink(value: AppRoute.wallpapers) {
                    CompactArtworkTile(imageName: "ModuleWallpapers", title: "Wallpapers")
                }
                .buttonStyle(.plain)

                NavigationLink(value: AppRoute.icons) {
                    CompactArtworkTile(imageName: "ModuleIcons", title: "App Icons")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var activeKeyboardSection: some View {
        ActiveKeyboardCard(coordinator: coordinator, keyboard: keyboard)
    }

    private var featuredFontsStrip: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialHeader(title: "Typography", subtitle: "See all")
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(Array(TextStyle.allCases.prefix(6)), id: \.self) { style in
                        Button {
                            coordinator.show(.fonts)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(verbatim: style.transform("FontBat"))
                                    .font(.title3)
                                    .foregroundStyle(Design.pureWhite)
                                    .lineLimit(1)
                                Text(style.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(Design.titanium)
                            }
                            .frame(width: 158, alignment: .leading)
                            .padding(16)
                            .chromeCard(cornerRadius: Design.radiusMD)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var curatedThemesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialHeader(title: "Collections", subtitle: "\(Theme.catalog.count) sets")
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(Theme.catalog.prefix(5)) { theme in
                        NavigationLink(value: AppRoute.theme(theme)) {
                            VStack(alignment: .leading, spacing: 8) {
                                ThemePreview(theme: theme, store: artwork.store)
                                    .equatable()
                                    .frame(width: 162, height: 238)
                                Text(theme.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Design.pureWhite)
                                Text(theme.category.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(Design.titanium)
                            }
                            .frame(width: 162)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var setupLink: some View {
        NavigationLink(value: AppRoute.guide) {
            HStack(spacing: 14) {
                Image("FontBatSigil")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Keyboard Installation")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Design.pureWhite)
                    Text("Enable FontBat in Settings with zero Full Access required.")
                        .font(.caption)
                        .foregroundStyle(Design.titanium)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Design.liquidChrome)
            }
            .padding(16)
            .chromeCard(cornerRadius: Design.radiusMD)
        }
        .buttonStyle(.plain)
    }
}

private struct ArtworkTile: View {
    let imageName: String
    let title: String
    let subtitle: String
    let height: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: height - 56)
                .padding(.top, 10)
                .padding(.horizontal, 10)
            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Design.sectionTitle(17, weight: .medium))
                    .foregroundStyle(Design.pureWhite)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Design.titanium)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Design.plateBackground, in: RoundedRectangle(cornerRadius: Design.radiusMD))
        .overlay(
            RoundedRectangle(cornerRadius: Design.radiusMD)
                .strokeBorder(Design.hairline, lineWidth: 0.8)
        )
    }
}

private struct CompactArtworkTile: View {
    let imageName: String
    let title: String

    var body: some View {
        VStack(spacing: 8) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(height: 60)
                .padding(.top, 10)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Design.pureWhite)
                .lineLimit(1)
                .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
        .background(Design.plateBackground, in: RoundedRectangle(cornerRadius: Design.radiusMD))
        .overlay(
            RoundedRectangle(cornerRadius: Design.radiusMD)
                .strokeBorder(Design.hairline, lineWidth: 0.8)
        )
    }
}

private struct ActiveKeyboardCard: View {
    let coordinator: AppCoordinator
    @ObservedObject var keyboard: KeyboardModel

    var body: some View {
        let theme = keyboard.library.preferences.theme
        VStack(alignment: .leading, spacing: 14) {
            EditorialHeader(title: "Active Keyboard", subtitle: theme.name ?? theme.id)
            Button {
                coordinator.show(.keyboard)
            } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(theme.name ?? theme.id)
                                .font(.headline)
                                .foregroundStyle(Design.pureWhite)
                            Text("Default style: \(keyboard.library.preferences.style.rawValue)")
                                .font(.caption)
                                .foregroundStyle(Design.titanium)
                        }
                        Spacer()
                        ChromeBadge(text: "Active", prominent: true)
                    }
                    HStack(spacing: 6) {
                        ForEach(["a", "b", "c", "♡"], id: \.self) { letter in
                            Text(letter)
                                .font(.title3.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .foregroundStyle(Color(theme.text.color))
                                .background(
                                    Color(theme.key.color).opacity(theme.keyOpacity),
                                    in: RoundedRectangle(cornerRadius: theme.radius)
                                )
                        }
                    }
                    .padding(10)
                    .background(theme.backgroundFill, in: RoundedRectangle(cornerRadius: Design.radiusSM + 4))
                }
                .padding(16)
                .chromeCard(cornerRadius: Design.radiusMD)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct SelectedThemeBanner: View {
    @ObservedObject var personal: PersonalModel

    var body: some View {
        if let theme = personal.selectedTheme {
            NavigationLink(value: AppRoute.theme(theme)) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(theme.palette.accent.tint)
                        .frame(width: 8, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Selected Theme")
                            .font(.caption)
                            .foregroundStyle(Design.titanium)
                        Text(theme.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Design.pureWhite)
                    }
                    Spacer()
                    Text("Setup")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Design.polishedSilver)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Design.liquidChrome)
                }
                .padding(14)
                .chromeCard(cornerRadius: Design.radiusMD)
            }
            .buttonStyle(.plain)
        }
    }
}

struct InstallationGuide: View {
    var body: some View {
        List {
            Section("Enable FontBat") {
                Text(
                    "Open Settings → General → Keyboard → Keyboards → Add New Keyboard. Choose FontBat under Third-Party Keyboards."
                )
            }
            .listRowBackground(Design.surface)

            Section("Switch Keyboards") {
                Text(
                    "In a text field, touch and hold the globe key and choose FontBat. Tap the globe on FontBat to cycle to the next keyboard."
                )
            }
            .listRowBackground(Design.surface)

            Section("Styles & Themes") {
                Text(
                    "Scroll the style row and tap a style. Tap ♡ for symbols, 123 for numbers and #+= for punctuation. Double-tap Shift for caps lock."
                )
                Text(
                    "In FontBat, select a theme and default text style under Keyboard. Reopen the keyboard to refresh saved preferences."
                )
                .foregroundStyle(Design.liquidChrome)
            }
            .listRowBackground(Design.surface)

            Section("Privacy & Access") {
                Text(
                    "Typing, built-in themes and styles work offline. FontBat reads saved preferences from the app’s shared container when available. No feature requires Full Access. The keyboard never records or sends your keystrokes."
                )
                Text(
                    "iOS uses its own keyboard for secure fields and certain phone number fields. Some apps disable third-party keyboards."
                )
                .foregroundStyle(Design.titanium)
            }
            .listRowBackground(Design.surface)
        }
        .scrollContentBackground(.hidden)
        .chromeScreenBackground()
        .navigationTitle("Keyboard setup")
        .navigationBarTitleDisplayMode(.inline)
    }
}
