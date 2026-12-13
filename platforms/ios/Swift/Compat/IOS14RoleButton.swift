import SwiftUI

struct IOS14RoleButton<Label: View>: View {
    let destructive: Bool
    let action: () -> Void
    let label: () -> Label

    init(
        destructive: Bool = true,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.destructive = destructive
        self.action = action
        self.label = label
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 15.0, *) {
            Button(
                role: destructive ? .destructive : nil,
                action: action,
                label: label
            )
        } else {
            Button(action: action, label: label)
        }
    }
}