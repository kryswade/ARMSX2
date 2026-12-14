import SwiftUI

enum IOS14SubmitLabel {
    case done
    case next
    case go
    case search
}

extension View {
    @ViewBuilder
    func ios14SubmitLabel(
        _ label: IOS14SubmitLabel
    ) -> some View {
        if #available(iOS 15.0, *) {
            switch label {
            case .done:
                self.submitLabel(.done)
            case .next:
                self.submitLabel(.next)
            case .go:
                self.submitLabel(.go)
            case .search:
                self.submitLabel(.search)
            }
        } else {
            self
        }
    }
}