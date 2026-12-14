import SwiftUI

extension View {
    @ViewBuilder
    func ios14GlassBackground<S: Shape>(
        clear: Bool,
        in shape: S
    ) -> some View {
        if #available(iOS 15.0, *) {
            if clear {
                self.background(.ultraThinMaterial, in: shape)
            } else {
                self.background(.regularMaterial, in: shape)
            }
        } else {
            self.background(
                shape.fill(
                    Color(.secondarySystemBackground)
                        .opacity(clear ? 0.65 : 0.92)
                )
            )
        }
    }
}