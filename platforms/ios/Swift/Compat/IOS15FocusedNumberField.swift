import SwiftUI

@available(iOS 15.0, *)
struct IOS15FocusedNumberField: View {
    @Binding var text: String
    @Binding var isFocused: Bool

    let keyboardType: UIKeyboardType
    let onSubmit: () -> Void

    @FocusState private var localFocus: Bool

    var body: some View {
        TextField("", text: $text)
            .focused($localFocus)
            .keyboardType(keyboardType)
            .submitLabel(.done)
            .onSubmit(onSubmit)
            .onChange(of: isFocused) { value in
                if localFocus != value {
                    localFocus = value
                }
            }
            .onChange(of: localFocus) { value in
                if isFocused != value {
                    isFocused = value
                }
            }
            .onAppear {
                localFocus = isFocused
            }
    }
}