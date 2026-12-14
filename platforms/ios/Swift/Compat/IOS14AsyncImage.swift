import SwiftUI
import UIKit
import Foundation

enum IOS14AsyncImagePhase {
    case empty
    case success(Image)
    case failure(Error)
}

@MainActor
final class IOS14ImageLoader: ObservableObject {
    @Published private(set) var phase: IOS14AsyncImagePhase = .empty

    private var task: URLSessionDataTask?
    private var currentURL: URL?
    private var generation = 0
    private var finished = false

    func load(_ url: URL?) {
        guard currentURL != url || (task == nil && !finished) else { return }

        cancel()
        currentURL = url
        finished = false
        phase = .empty

        guard let url else { return }

        let requestGeneration = generation

        task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                guard self.generation == requestGeneration else { return }

                self.task = nil
                self.finished = true

                if let error {
                    self.phase = .failure(error)
                    return
                }

                guard
                    let response = response as? HTTPURLResponse,
                    (200...299).contains(response.statusCode),
                    let data,
                    let image = UIImage(data: data)
                else {
                    self.phase = .failure(
                        NSError(
                            domain: "IOS14AsyncImage",
                            code: -1,
                            userInfo: [
                                NSLocalizedDescriptionKey: "Image download failed"
                            ]
                        )
                    )
                    return
                }

                self.phase = .success(Image(uiImage: image))
            }
        }

        task?.resume()
    }

    func cancel() {
        generation += 1
        task?.cancel()
        task = nil
        currentURL = nil
        finished = false
    }
}

struct IOS14AsyncImage<Content: View>: View {
    let url: URL?
    let content: (IOS14AsyncImagePhase) -> Content

    @StateObject private var loader = IOS14ImageLoader()

    init(
        url: URL?,
        @ViewBuilder content: @escaping (IOS14AsyncImagePhase) -> Content
    ) {
        self.url = url
        self.content = content
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 15.0, *) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    content(.empty)
                case .success(let image):
                    content(.success(image))
                case .failure(let error):
                    content(.failure(error))
                @unknown default:
                    content(.empty)
                }
            }
        } else {
            content(loader.phase)
                .onAppear {
                    loader.load(url)
                }
                .onChange(of: url) { newURL in
                    loader.load(newURL)
                }
                .onDisappear {
                    loader.cancel()
                }
        }
    }
}

extension IOS14AsyncImage {
    init<ImageContent: View, Placeholder: View>(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> ImageContent,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) where Content == _ConditionalContent<ImageContent, Placeholder> {
        self.init(url: url) { phase in
            switch phase {
            case .success(let image):
                content(image)
            case .empty, .failure:
                placeholder()
            }
        }
    }
}
