import SwiftUI

extension View {
    @ViewBuilder
    func ios14RemovalConfirmation(
        title: String,
        message: String,
        actionTitle: String,
        cancelTitle: String,
        isPresented: Binding<Bool>,
        destructive: Bool = true,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.confirmationDialog(
                title,
                isPresented: isPresented,
                titleVisibility: .visible
            ) {
                Button(
                    actionTitle,
                    role: destructive ? .destructive : nil
                ) {
                    onConfirm()
                }
                Button(cancelTitle, role: .cancel) {
                    onCancel()
                }
            } message: {
                Text(message)
            }
        } else {
            self.actionSheet(isPresented: isPresented) {
                ActionSheet(
                    title: Text(title),
                    message: Text(message),
                    buttons: [
                        destructive
                        ? .destructive(Text(actionTitle), action: onConfirm)
                        : .default(Text(actionTitle), action: onConfirm),
                        .cancel(Text(cancelTitle), action: onCancel)
                    ]
                )
            }
        }
    }
}