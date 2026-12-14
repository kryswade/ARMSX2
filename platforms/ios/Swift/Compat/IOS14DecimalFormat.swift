import Foundation

enum IOS14DecimalFormat {
    static func string(
        value: Double,
        decimals: Int,
        trimsTrailingZeros: Bool,
        showsSign: Bool,
        locale: Locale
    ) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.roundingMode = .halfUp

        formatter.minimumFractionDigits =
            trimsTrailingZeros ? 0 : decimals

        formatter.maximumFractionDigits = decimals

        if showsSign {
            formatter.positivePrefix = formatter.plusSign
        }

        return formatter.string(
            from: NSNumber(value: value)
        ) ?? String(value)
    }
}