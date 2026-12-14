import SwiftUI

extension View {
    @ViewBuilder
    func ios14ListRowSpacing(_ spacing: CGFloat?) -> some View {
        if #available(iOS 17.0, *) {
            self.listRowSpacing(spacing)
        } else {
            self
        }
    }
}