import SwiftUI

extension View {
    @ViewBuilder
    func ios14NumberKeyboardToolbar(
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(title, action: action)
                }
            }
        } else {
            self
        }
    }
}