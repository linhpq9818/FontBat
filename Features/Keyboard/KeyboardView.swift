import SwiftUI

struct KeyboardView: View {
    @ObservedObject var model: KeyboardModel
    let coordinator: AppCoordinator

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if model.ready {
                    // Compact editorial artwork header
                    HStack(spacing: 14) {
                        Image("ModuleKeyboard")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 82, height: 74)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Keyboard Studio")
                                .font(Design.sectionTitle(20, weight: .medium))
                                .foregroundStyle(Design.pureWhite)
                            Text("Preview themes, pick a default font, or build your own.")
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

                    KeyboardPreview(preferences: model.library.preferences, selectStyle: model.choose)
                        .padding(10)
                        .chromeCard(cornerRadius: Design.radiusMD)

                    HStack {
                        Text("Default style")
                            .font(.subheadline)
                            .foregroundStyle(Design.liquidChrome)
                        Spacer()
                        Picker(
                            "Default style",
                            selection: Binding(
                                get: { model.library.preferences.style },
                                set: model.choose
                            )
                        ) {
                            ForEach(TextStyle.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .tint(Design.pureWhite)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .chromeCard(cornerRadius: Design.radiusMD)

                    if model.synced == false {
                        ChromeBanner(
                            text: "Saved on this device. The keyboard needs a shared App Group to read these settings.",
                            systemImage: "exclamationmark.circle"
                        )
                    }

                    CategoryBar(
                        values: [nil] + KeyboardTheme.Category.allCases.map(Optional.some),
                        selected: $model.category
                    ) { $0?.rawValue ?? "All" }

                    if model.themes.isEmpty {
                        ChromeEmptyState(
                            title: "No themes here",
                            message: "Create a custom keyboard theme with the + button."
                        )
                    } else {
                        EditorialHeader(title: "Themes", subtitle: "\(model.themes.count) available")
                        ForEach(model.themes) { theme in
                            let isActive = theme.id == model.library.preferences.theme.id
                            HStack(spacing: 12) {
                                Button {
                                    model.apply(theme)
                                } label: {
                                    HStack(spacing: 14) {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(theme.backgroundFill)
                                            .frame(width: 64, height: 48)
                                            .overlay {
                                                Text("Aa")
                                                    .font(.subheadline.weight(.semibold))
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 4)
                                                    .foregroundStyle(Color(theme.text.color))
                                                    .background(
                                                        Color(theme.key.color).opacity(theme.keyOpacity),
                                                        in: RoundedRectangle(cornerRadius: min(theme.radius, 8))
                                                    )
                                            }
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .strokeBorder(Design.hairline, lineWidth: 0.7)
                                            )
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(theme.name ?? theme.id)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(Design.pureWhite)
                                            Text(theme.category.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(Design.titanium)
                                        }
                                        Spacer()
                                        if isActive {
                                            ChromeBadge(text: "Active", prominent: true)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Menu {
                                    Button("Edit theme") { coordinator.edit(theme) }
                                    if theme.category == .custom {
                                        Button("Delete", role: .destructive) { model.deleting = theme }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Design.polishedSilver)
                                        .frame(width: 32, height: 32)
                                        .background(Design.surfaceElevated, in: Circle())
                                }
                                .accessibilityLabel("Theme options")
                            }
                            .padding(12)
                            .background(Design.surface, in: RoundedRectangle(cornerRadius: Design.radiusMD))
                            .overlay(
                                RoundedRectangle(cornerRadius: Design.radiusMD)
                                    .strokeBorder(
                                        isActive ? Design.polishedSilver.opacity(0.6) : Design.hairline,
                                        lineWidth: isActive ? 1.1 : 0.8
                                    )
                            )
                        }
                    }
                } else if model.busy {
                    ChromeLoadingView(label: "Loading keyboards")
                } else {
                    Button("Retry loading themes") { Task { await model.load() } }
                        .buttonStyle(ChromePrimaryButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 70)
        }
        .chromeScreenBackground()
        .disabled(model.busy)
        .navigationTitle("Keyboard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.guide) {
                    Label("Installation guide", systemImage: "questionmark.circle")
                        .foregroundStyle(Design.polishedSilver)
                }
                Button {
                    coordinator.edit(model.library.preferences.theme, copy: true)
                } label: {
                    Label("Create theme", systemImage: "plus")
                        .foregroundStyle(Design.pureWhite)
                }
                .disabled(!model.ready || model.busy)
            }
        }
        .alert(
            "Delete theme?",
            isPresented: Binding(get: { model.deleting != nil }, set: { if !$0 { model.deleting = nil } })
        ) {
            Button("Delete", role: .destructive) { if let theme = model.deleting { model.remove(theme) } }
            Button("Cancel", role: .cancel) {}
        }
        .themeError(model)
    }
}

extension View {
    func themeError(_ model: KeyboardModel) -> some View {
        alert(
            "Theme storage",
            isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })
        ) {
            Button("OK") { model.error = nil }
        } message: {
            Text(model.error ?? "")
        }
    }
}
