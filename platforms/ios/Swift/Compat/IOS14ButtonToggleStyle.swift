import SwiftUI

extension View {
    @ViewBuilder
    func ios14ButtonToggleStyle() -> some View {
        if #available(iOS 15.0, *) {
            self.toggleStyle(.button)
        } else {
            self.toggleStyle(SwitchToggleStyle())
        }
    }
}