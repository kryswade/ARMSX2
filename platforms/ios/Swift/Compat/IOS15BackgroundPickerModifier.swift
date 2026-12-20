import SwiftUI

struct IOS15BackgroundPickerModifier: ViewModifier {

    @Binding var isPresented: Bool
    let onFile: (URL?) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
        } else {
            content.ios14Sheet(isPresented: $isPresented) {
                IOS15BackgroundMediaPicker { url in
                    isPresented = false
                    onFile(url)
                }
            }
        }
    }
}