import SwiftUI

extension View {
    @ViewBuilder
    func ios14BottomBarInset<Bar: View>(
        spacing: CGFloat,
        @ViewBuilder content: () -> Bar
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.safeAreaInset(edge: .bottom, spacing: spacing) {
                content()
            }
        } else {
            self.overlay(alignment: .bottom) {
                content()
            }
        }
    }
}