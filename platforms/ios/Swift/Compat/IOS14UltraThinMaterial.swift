import SwiftUI

extension Shape {
    @ViewBuilder
    func ios14UltraThinMaterial() -> some View {
        if #available(iOS 15.0, *) {
            self.fill(.ultraThinMaterial)
        } else {
            self.fill(
                Color(.secondarySystemBackground)
                    .opacity(0.78)
            )
        }
    }
}