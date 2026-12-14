import Foundation

extension BinaryInteger {
    func ios14Formatted() -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = .autoupdatingCurrent

        return formatter.string(
            from: NSNumber(value: Int64(self))
        ) ?? String(self)
    }
}