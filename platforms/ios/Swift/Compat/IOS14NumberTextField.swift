import SwiftUI
import UIKit

struct IOS14NumberTextField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isFocused: Bool

    let keyboardType: UIKeyboardType
    let doneTitle: String
    let onSubmit: () -> Void

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        context.coordinator.activeField = field
        field.keyboardType = keyboardType
        field.returnKeyType = .done

        let toolbar = UIToolbar()
        toolbar.sizeToFit()

        let doneButton = UIBarButtonItem(
            title: doneTitle,
            style: .done,
            target: context.coordinator,
            action: #selector(Coordinator.donePressed)
        )

        toolbar.items = [
            UIBarButtonItem(
                barButtonSystemItem: .flexibleSpace,
                target: nil,
                action: nil
            ),
            doneButton
        ]

        field.inputAccessoryView = toolbar
        field.textAlignment = .right
        field.borderStyle = .none
        field.addTarget(
            context.coordinator,
            action: #selector(Coordinator.textChanged(_:)),
            for: .editingChanged
        )
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self

        if field.text != text {
            field.text = text
        }

        field.keyboardType = keyboardType

        if isFocused && !field.isFirstResponder {
            DispatchQueue.main.async {
                field.becomeFirstResponder()
            }
        } else if !isFocused && field.isFirstResponder {
            field.resignFirstResponder()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        weak var activeField: UITextField?

        @objc func donePressed() {
            parent.onSubmit()
            activeField?.resignFirstResponder()
        }
        var parent: IOS14NumberTextField

        init(_ parent: IOS14NumberTextField) {
            self.parent = parent
        }

        @objc func textChanged(_ field: UITextField) {
            parent.text = field.text ?? ""
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            parent.isFocused = true
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            parent.isFocused = false
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.onSubmit()
            textField.resignFirstResponder()
            return true
        }
    }
}