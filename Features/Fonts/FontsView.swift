import SwiftUI

struct FontsView: View {
    private enum SectionTab: String, CaseIterable {
        case styles = "Styles"
        case frames = "Frames"
        case symbols = "Symbols"
    }

    let model: FontsModel
    let coordinator: AppCoordinator
    @ObservedObject private var catalog: FontsModel.Catalog
    @FocusState private var editing: Bool
    @State private var section = SectionTab.styles
    @State private var frameCategory = "All"
    @State private var copiedId: String?

    init(model: FontsModel, coordinator: AppCoordinator) {
        self.model = model
        self.coordinator = coordinator
        self.catalog = model.catalog
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                FontInput(input: model.input, update: model.update, editing: $editing)

                Picker("Section", selection: $section) {
                    ForEach(SectionTab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                ChromeOrnamentDivider()

                switch section {
                case .styles:
                    stylesSection
                case .frames:
                    framesSection
                case .symbols:
                    symbolsSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .chromeScreenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Fonts")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $catalog.search, prompt: "Search styles")
        .onAppear { model.refresh() }
        .onDisappear { model.stop() }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { editing = false }
                    .fontWeight(.semibold)
                    .foregroundStyle(Design.pureWhite)
            }
        }
    }

    @ViewBuilder
    private var stylesSection: some View {
        CategoryBar(values: TextStyle.Category.allCases, selected: $catalog.category) { $0.rawValue }

        Text("Unicode styles change the characters you share. Your iOS font stays the same.")
            .font(.footnote)
            .foregroundStyle(Design.titanium)

        let styles = catalog.styles
        if styles.isEmpty {
            ChromeEmptyState(
                title: "No styles found",
                message: "No Unicode styles match “\(catalog.search)”."
            )
        } else {
            LazyVStack(spacing: 12) {
                ForEach(styles) { style in
                    let isPreferred = catalog.preferred == style
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            Text(style.rawValue)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(isPreferred ? Design.pureWhite : Design.titanium)
                            if isPreferred {
                                ChromeBadge(text: "Default", prominent: true)
                            }
                            Spacer()
                            FontActions(
                                style: style,
                                model: model,
                                coordinator: coordinator,
                                feedback: model.feedback
                            )
                        }
                        FontPreview(style: style, results: model.results)
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 16)
                    .chromeCard(cornerRadius: Design.radiusMD)
                }
            }
        }
    }

    @ViewBuilder
    private var framesSection: some View {
        let categories = ["All", "Symmetrical", "Asymmetrical", "Gothic", "Wings", "Celestial", "Dividers", "Minimal"]
        CategoryBar(values: categories, selected: $frameCategory) { $0 }

        let frames = TextFramePreset.all.filter { frameCategory == "All" || $0.category == frameCategory }
        LazyVStack(spacing: 12) {
            ForEach(frames) { frame in
                let rendered = frame.apply(to: model.input.text)
                let isCopied = copiedId == frame.id
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(frame.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Design.titanium)
                        Text(verbatim: rendered)
                            .font(.title3)
                            .foregroundStyle(Design.pureWhite)
                            .lineLimit(2)
                    }
                    Spacer()
                    Button {
                        copyText(rendered, id: frame.id)
                    } label: {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.subheadline)
                            .foregroundStyle(isCopied ? Design.pureWhite : Design.polishedSilver)
                            .frame(width: 34, height: 34)
                            .background(Design.surfaceElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.success, trigger: isCopied)
                    .accessibilityLabel("Copy \(frame.name)")
                }
                .padding(16)
                .chromeCard(cornerRadius: Design.radiusMD)
            }
        }
    }

    @ViewBuilder
    private var symbolsSection: some View {
        Text("Tap any composition to copy or insert it into your text.")
            .font(.footnote)
            .foregroundStyle(Design.titanium)

        LazyVStack(alignment: .leading, spacing: 20) {
            ForEach(SpecialText.cybersigilismCategories) { category in
                VStack(alignment: .leading, spacing: 10) {
                    EditorialHeader(title: category.name, subtitle: "\(category.items.count)")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 10)], spacing: 10) {
                        ForEach(Array(category.items.enumerated()), id: \.offset) { idx, symbol in
                            let key = "\(category.id)-\(idx)"
                            let isCopied = copiedId == key
                            Button {
                                copyText(symbol, id: key)
                                model.update(model.input.text + symbol)
                            } label: {
                                Text(verbatim: symbol)
                                    .font(.subheadline)
                                    .foregroundStyle(isCopied ? Design.obsidian : Design.pureWhite)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .frame(maxWidth: .infinity, minHeight: 42)
                                    .padding(.horizontal, 8)
                                    .background(
                                        isCopied ? AnyShapeStyle(Design.chromeSheen) : AnyShapeStyle(Design.surface),
                                        in: RoundedRectangle(cornerRadius: Design.radiusSM)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: Design.radiusSM)
                                            .strokeBorder(Design.hairline, lineWidth: 0.8)
                                    )
                            }
                            .buttonStyle(.plain)
                            .sensoryFeedback(.selection, trigger: isCopied)
                        }
                    }
                }
            }
        }
    }

    private func copyText(_ value: String, id: String) {
        UIPasteboard.general.string = value
        copiedId = id
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            if copiedId == id { copiedId = nil }
        }
    }
}

private struct FontInput: View {
    @ObservedObject var input: FontsModel.Input
    let update: @MainActor @Sendable (String) -> Void
    let editing: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(
                "Type to preview styles",
                text: Binding(get: { input.text }, set: update),
                axis: .vertical
            )
            .font(.title3)
            .foregroundStyle(Design.pureWhite)
            .lineLimit(2...5)
            .focused(editing)
            .padding(16)
            .background(Design.surface, in: RoundedRectangle(cornerRadius: Design.radiusMD))
            .overlay(
                RoundedRectangle(cornerRadius: Design.radiusMD)
                    .strokeBorder(
                        editing.wrappedValue ? Design.polishedSilver.opacity(0.65) : Design.hairline,
                        lineWidth: 0.9
                    )
            )

            HStack(spacing: 10) {
                symbols("Symbols", items: SpecialText.symbols)
                symbols("Kaomoji", items: SpecialText.kaomoji)
                Spacer()
                Button("Clear") { update("") }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(input.text.isEmpty ? Design.titanium : Design.destructive)
                    .disabled(input.text.isEmpty)
            }
        }
    }

    private func symbols(_ title: String, items: [String]) -> some View {
        Menu {
            ForEach(items, id: \.self) { item in
                Button(item) { update(input.text + item) }
            }
        } label: {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(Design.polishedSilver)
                .background(Design.surfaceElevated, in: Capsule())
                .overlay(Capsule().strokeBorder(Design.hairline, lineWidth: 0.8))
        }
    }
}

private struct FontActions: View {
    let style: TextStyle
    let model: FontsModel
    let coordinator: AppCoordinator
    @ObservedObject var feedback: FontsModel.Feedback

    var body: some View {
        HStack(spacing: 8) {
            let copied = feedback.copied == style
            Button {
                model.perform(style)
            } label: {
                Label("Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.subheadline)
                    .foregroundStyle(copied ? Design.pureWhite : (feedback.enabled ? Design.polishedSilver : Design.titanium))
                    .frame(width: 32, height: 32)
                    .background(Design.surfaceElevated, in: Circle())
            }
            .labelStyle(.iconOnly)
            .disabled(!feedback.enabled)
            .sensoryFeedback(.success, trigger: copied)

            Button {
                model.perform(style, share: coordinator)
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
                    .font(.subheadline)
                    .foregroundStyle(feedback.enabled ? Design.polishedSilver : Design.titanium)
                    .frame(width: 32, height: 32)
                    .background(Design.surfaceElevated, in: Circle())
            }
            .labelStyle(.iconOnly)
            .disabled(!feedback.enabled)
        }
    }
}

private struct FontPreview: View {
    let style: TextStyle
    @ObservedObject var results: FontsModel.Results

    var body: some View {
        Text(verbatim: results.previews.values[style] ?? "")
            .font(.title2)
            .foregroundStyle(Design.pureWhite)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    var completion: (@Sendable () -> Void)? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let completion {
            controller.completionWithItemsHandler = { _, _, _, _ in completion() }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
