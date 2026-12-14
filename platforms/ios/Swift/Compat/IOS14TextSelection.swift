import SwiftUI

extension View {
    @ViewBuilder
    func ios14TextSelectionEnabled() -> some View {
        if #available(iOS 15.0, *) {
            self.textSelection(.enabled)
        } else {
            self
        }
    }
}