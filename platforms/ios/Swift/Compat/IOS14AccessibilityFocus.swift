import SwiftUI

@available(iOS 15.0, *)
private struct IOS15AccessibilityFocusModifier: ViewModifier {
    @Binding var focused: Bool
    @AccessibilityFocusState private var accessibilityFocus: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($accessibilityFocus)
            .onChange(of: focused) { value in
                if accessibilityFocus != value {
                    accessibilityFocus = value
                }
            }
            .onChange(of: accessibilityFocus) { value in
                if focused != value {
                    focused = value
                }
            }
            .onAppear {
                accessibilityFocus = focused
            }
    }
}

extension View {
    @ViewBuilder
    func ios14AccessibilityFocused(
        _ focused: Binding<Bool>
    ) -> some View {
        if #available(iOS 15.0, *) {
            modifier(
                IOS15AccessibilityFocusModifier(focused: focused)
            )
        } else {
            self
        }
    }
}