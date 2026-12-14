import SwiftUI

extension View {
    @ViewBuilder
    func ios14SafeAreaTopSpacing(_ height: CGFloat) -> some View {
        if #available(iOS 15.0, *) {
            self.safeAreaInset(edge: .top) {
                Color.clear.frame(height: height)
            }
        } else {
            self.padding(.top, height)
        }
    }

    @ViewBuilder
    func ios14SafeAreaBottomSpacing(_ height: CGFloat) -> some View {
        if #available(iOS 15.0, *) {
            self.safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: height)
            }
        } else {
            self.padding(.bottom, height)
        }
    }
}