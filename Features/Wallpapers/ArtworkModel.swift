import Combine
import SwiftUI

@MainActor
final class ArtworkModel: ObservableObject {
    let store: ArtworkStore
    @Published var wallpaperCategory: CollectionStyle?
    @Published var iconCategory: CollectionStyle?
    @Published var error: String?
    @Published var message: String?
    @Published private(set) var busy = false

    init(store: ArtworkStore) { self.store = store }

    func export(_ names: [String], crop: WallpaperCrop? = nil, share: Bool, coordinator: AppCoordinator) {
        guard !busy, !names.isEmpty else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                var urls: [URL] = []
                for name in names { urls.append(try await store.export(name, crop: crop)) }
                if share {
                    coordinator.sheet = .files(urls)
                } else {
                    try await store.save(urls)
                    message = "Saved to Photos"
                }
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

struct ArtworkImage: View {
    let store: ArtworkStore
    let name: String
    var pixels: Int? = 420
    var crop: WallpaperCrop?
    @StateObject private var model = ImageModel()

    private struct Request: Hashable {
        let name: String
        let pixels: Int?
    }

    private class ImageModel: ObservableObject {
        enum State {
            case loading
            case loaded(UIImage)
            case failed
        }
        @Published var state = State.loading
    }

    var body: some View {
        Design.surfaceElevated
            .overlay {
                switch model.state {
                case .loaded(let image):
                    if let crop, !crop.original {
                        GeometryReader { bounds in
                            let rect = crop.rectangle(width: image.size.width, height: image.size.height)
                            let x = bounds.size.width / rect.width
                            let y = bounds.size.height / rect.height
                            Image(uiImage: image).resizable()
                                .frame(width: image.size.width * x, height: image.size.height * y)
                                .offset(x: -rect.minX * x, y: -rect.minY * y)
                        }
                    } else {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                case .failed:
                    Image(systemName: "photo.badge.exclamationmark")
                        .foregroundStyle(Design.destructive)
                case .loading:
                    ProgressView().tint(Design.polishedSilver)
                }
            }
            .clipped()
            .task(id: Request(name: name, pixels: pixels)) {
                do {
                    let loaded = try await store.preview(name, pixels: pixels)
                    if !Task.isCancelled {
                        model.state = .loaded(loaded)
                    }
                } catch { if !Task.isCancelled { model.state = .failed } }
            }
    }
}

struct ExportButtons: View {
    let names: [String]
    var crop: WallpaperCrop?
    @ObservedObject var model: ArtworkModel
    let coordinator: AppCoordinator

    var body: some View {
        HStack(spacing: 10) {
            Button {
                model.export(names, crop: crop, share: false, coordinator: coordinator)
            } label: {
                Label("Save to Photos", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChromePrimaryButtonStyle())

            Button {
                model.export(names, crop: crop, share: true, coordinator: coordinator)
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(ChromeSecondaryButtonStyle())
        }
        .disabled(model.busy || names.isEmpty)
        .alert(
            "Export",
            isPresented: Binding(
                get: { model.error != nil || model.message != nil },
                set: {
                    if !$0 {
                        model.error = nil
                        model.message = nil
                    }
                })
        ) {
            Button("OK") {
                model.error = nil
                model.message = nil
            }
        } message: {
            Text(model.error ?? model.message ?? "")
        }
    }
}
