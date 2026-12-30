import Combine
import UIKit

@MainActor
final class FontsModel {
    final class Input: ObservableObject {
        @Published var text = ""
    }

    final class Catalog: ObservableObject {
        @Published var preferred = TextStyle.plain
        @Published var search = ""
        @Published var category = TextStyle.Category.all

        var styles: [TextStyle] {
            let matches = TextStyle.allCases.filter {
                (category == .all || $0.category == category)
                    && (search.isEmpty || $0.rawValue.localizedStandardContains(search))
            }
            guard let index = matches.firstIndex(of: preferred), index != 0 else { return matches }
            var ordered = matches
            ordered.remove(at: index)
            ordered.insert(preferred, at: 0)
            return ordered
        }
    }

    final class Feedback: ObservableObject {
        @Published var enabled = false
        @Published var copied: TextStyle?
    }

    struct Previews: Sendable {
        let source: String
        let values: [TextStyle: String]

        static let sample = Previews(source: "", values: render("FontBat 123"))

        static func render(_ text: String) -> [TextStyle: String] {
            var result: [TextStyle: String] = [:]
            result.reserveCapacity(TextStyle.allCases.count)
            for style in TextStyle.allCases {
                if Task.isCancelled { break }
                result[style] = style.transform(text)
            }
            return result
        }

        func matches(_ text: String) -> Bool {
            // Canonically equivalent strings can have different scalar representations.
            source.utf8.elementsEqual(text.utf8)
        }
    }

    final class Results: ObservableObject {
        @Published var previews = Previews.sample
    }

    private actor Renderer {
        func previews(for text: String) throws -> Previews {
            try Task.checkCancellation()
            let values = Previews.render(text)
            try Task.checkCancellation()
            return Previews(source: text, values: values)
        }

        func value(_ style: TextStyle, text: String) -> String {
            style.transform(text)
        }
    }

    let input = Input()
    let catalog = Catalog()
    let feedback = Feedback()
    let results = Results()
    private let renderer = Renderer()
    private var previewTask: Task<Void, Never>?
    private var actionTask: Task<Void, Never>?
    private var feedbackTask: Task<Void, Never>?

    func update(_ text: String) {
        let enabled = !text.isEmpty
        if feedback.enabled != enabled { feedback.enabled = enabled }
        input.text = text
        refresh()
    }

    func refresh() {
        previewTask?.cancel()
        let text = input.text
        if text.isEmpty {
            if !results.previews.source.isEmpty { results.previews = .sample }
            return
        }
        if results.previews.matches(text) { return }
        previewTask = Task(priority: .userInitiated) { [weak self, renderer] in
            do {
                if text.utf8.count > 512 { try await Task.sleep(for: .milliseconds(40)) }
                let previews = try await renderer.previews(for: text)
                guard !Task.isCancelled else { return }
                self?.results.previews = previews
            } catch { return }
        }
    }

    func stop() {
        previewTask?.cancel()
        actionTask?.cancel()
        feedbackTask?.cancel()
        feedback.copied = nil
    }

    func perform(_ style: TextStyle, share: AppCoordinator? = nil) {
        let text = input.text
        guard !text.isEmpty else { return }
        actionTask?.cancel()
        let current = results.previews
        if current.matches(text), let value = current.values[style] {
            deliver(value, style: style, share: share)
            return
        }
        // Capture the text at the tap, even if the preview is still rendering.
        actionTask = Task { [weak self, renderer] in
            let value = await renderer.value(style, text: text)
            guard !Task.isCancelled else { return }
            self?.deliver(value, style: style, share: share)
        }
    }

    private func deliver(_ value: String, style: TextStyle, share: AppCoordinator?) {
        if let share {
            share.sheet = .share(value)
            return
        }
        UIPasteboard.general.string = value
        feedback.copied = style
        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { self?.feedback.copied = nil }
        }
    }
}
