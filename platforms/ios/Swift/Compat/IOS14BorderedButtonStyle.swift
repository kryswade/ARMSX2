import SwiftUI

private struct IOS14LegacyBorderedStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundColor(
                prominent ? Color.white : Color.accentColor
            )
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        prominent
                        ? Color.accentColor
                        : Color.accentColor.opacity(0.12)
                    )
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    @ViewBuilder
    func ios14BorderedButtonStyle(
        prominent: Bool = false
    ) -> some View {
        if #available(iOS 15.0, *) {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        } else {
            self.buttonStyle(
                IOS14LegacyBorderedStyle(prominent: prominent)
            )
        }
    }
}