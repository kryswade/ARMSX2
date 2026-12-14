import SwiftUI

extension View {
    @ViewBuilder
    func ios14SwipeActions<Actions: View>(
        allowsFullSwipe: Bool = true,
        @ViewBuilder content: () -> Actions
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.swipeActions(
                edge: .trailing,
                allowsFullSwipe: allowsFullSwipe,
                content: content
            )
        } else {
            self.contextMenu {
                content()
            }
        }
    }
}