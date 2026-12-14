import SwiftUI

extension View {
    @ViewBuilder
    func ios14InfoAlert(
        title: String,
        message: String,
        isPresented: Binding<Bool>,
        okTitle: String,
        onDismiss: @escaping () -> Void
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.alert(title, isPresented: isPresented) {
                Button(okTitle) {
                    onDismiss()
                }
            } message: {
                Text(message)
            }
        } else {
            self.alert(isPresented: isPresented) {
                Alert(
                    title: Text(title),
                    message: Text(message),
                    dismissButton: .default(Text(okTitle)) {
                        onDismiss()
                    }
                )
            }
        }
    }
}