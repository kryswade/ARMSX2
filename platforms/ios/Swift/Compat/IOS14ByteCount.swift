import Foundation

enum IOS14ByteCount {
    static func string(from bytes: Int64) -> String {
        ByteCountFormatter.string(
            fromByteCount: bytes,
            countStyle: .file
        )
    }
}