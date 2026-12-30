import Combine
import SwiftUI

extension KeyboardTheme {
    var backgroundFill: LinearGradient {
        LinearGradient(
            colors: [background.tint, (gradientEnd ?? background).tint],
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

@MainActor
private final class PreviewModel: ObservableObject {
    @Published var sample = ""
}

struct KeyboardPreview: View {
    let preferences: KeyboardPreferences
    let selectStyle: (TextStyle) -> Void
    @StateObject private var model = PreviewModel()

    var body: some View {
        VStack(spacing: 8) {
            SampleText(model: model)
            PanelView(preferences: preferences, model: model, selectStyle: selectStyle)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Design.hairline, lineWidth: 0.8)
                )
        }
    }
}

private struct SampleText: View {
    @ObservedObject var model: PreviewModel

    var body: some View {
        HStack {
            Text(verbatim: model.sample.isEmpty ? "Try the keyboard" : model.sample)
                .font(.subheadline)
                .foregroundStyle(model.sample.isEmpty ? Design.titanium : Design.pureWhite)
                .lineLimit(3)
            Spacer()
            Button("Clear") { model.sample = "" }
                .font(.caption.weight(.medium))
                .foregroundStyle(model.sample.isEmpty ? Design.titanium : Design.destructive)
                .disabled(model.sample.isEmpty)
        }
        .padding(.horizontal, 4)
    }
}

private struct PanelView: UIViewRepresentable {
    let preferences: KeyboardPreferences
    let model: PreviewModel
    let selectStyle: (TextStyle) -> Void

    func makeCoordinator() -> KeyboardSurface { KeyboardSurface() }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        let traits = uiView.traitCollection
        let height = KeyboardLayoutEngine.preferredHeight(
            width: width, safeArea: .zero, idiom: traits.userInterfaceIdiom,
            orientation: uiView.window?.windowScene?.effectiveGeometry.interfaceOrientation ?? .unknown,
            verticalSizeClass: traits.verticalSizeClass)
        return CGSize(width: width, height: height)
    }

    func makeUIView(context: Context) -> UIView {
        let root = UIView()
        context.coordinator.install(in: root)
        let panel = context.coordinator.panel
        panel.insert = { [weak model] in model?.sample += $0 }
        panel.delete = { [weak model] in
            if let model, !model.sample.isEmpty { model.sample.removeLast() }
        }
        return root
    }

    func updateUIView(_ root: UIView, context: Context) {
        context.coordinator.panel.selectStyle = selectStyle
        context.coordinator.configure(preferences)
    }
}
