import SwiftUI

struct IOS14TitledRoleButton: View {
    let title: String
    let role: IOS14ButtonRole
    let action: () -> Void

    init(
        _ title: String,
        role: IOS14ButtonRole,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.role = role
        self.action = action
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 15.0, *) {
            Button(
                title,
                role: role == .cancel ? .cancel : .destructive,
                action: action
            )
        } else {
            Button(title, action: action)
        }
    }
}