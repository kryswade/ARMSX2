import Foundation

extension URLSession {
    func ios14Download(from url: URL) async throws -> (URL, URLResponse) {
        if #available(iOS 15.0, *) {
            return try await download(from: url)
        }

        return try await withCheckedThrowingContinuation { continuation in
            let task = downloadTask(with: url) { temporaryURL, response, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let temporaryURL, let response else {
                    continuation.resume(throwing: URLError(.unknown))
                    return
                }

                do {
                    let destination = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString)

                    try FileManager.default.moveItem(
                        at: temporaryURL,
                        to: destination
                    )

                    continuation.resume(returning: (destination, response))
                } catch {
                    continuation.resume(throwing: error)
                }
            }

            task.resume()
        }
    }
}
