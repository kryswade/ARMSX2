import SwiftUI

extension View {
    @ViewBuilder
    func ios14OnSubmit(
        _ action: @escaping () -> Void
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.onSubmit(action)
        } else {
            self
        }
    }
}