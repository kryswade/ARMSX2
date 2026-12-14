import SwiftUI
import UIKit

private struct IOS14UIKitTextInputAlert: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    @Binding var text: String

    let title: String
    let message: String?
    let placeholder: String
    let confirmTitle: String
    let cancelTitle: String
    let requiresNonEmptyText: Bool
    let onConfirm: () -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func updateUIViewController(
        _ controller: UIViewController,
        context: Context
    ) {
        let coordinator = context.coordinator

        coordinator.text = $text
        coordinator.isPresented = $isPresented
        coordinator.onConfirm = onConfirm
        coordinator.onCancel = onCancel

        if isPresented {
            guard coordinator.alert == nil else { return }

            let alert = UIAlertController(
                title: title,
                message: message,
                preferredStyle: .alert
            )

            alert.addTextField { field in
                field.placeholder = placeholder
                field.text = text
                field.addTarget(
                    coordinator,
                    action: #selector(Coordinator.textChanged(_:)),
                    for: .editingChanged
                )
            }

            alert.addAction(
                UIAlertAction(
                    title: cancelTitle,
                    style: .cancel
                ) { _ in
                    coordinator.finish(confirm: false)
                }
            )

            alert.addAction(
                UIAlertAction(
                    title: confirmTitle,
                    style: .default
                ) { _ in
                    coordinator.finish(confirm: true)
                }
            )

            coordinator.alert = alert
            coordinator.requiresNonEmptyText = requiresNonEmptyText
            coordinator.updateConfirmEnabled()

            DispatchQueue.main.async {
                guard coordinator.alert === alert,
                      controller.view.window != nil,
                      controller.presentedViewController == nil else {
                    return
                }

                controller.present(alert, animated: true)
            }

        } else if let alert = coordinator.alert {
            coordinator.alert = nil
            alert.dismiss(animated: true)
        }
    }

    final class Coordinator: NSObject {
        var alert: UIAlertController?
        var text: Binding<String>?
        var isPresented: Binding<Bool>?
        var onConfirm: (() -> Void)?
        var onCancel: (() -> Void)?
        var requiresNonEmptyText = false

        @objc func textChanged(_ field: UITextField) {
            text?.wrappedValue = field.text ?? ""
            updateConfirmEnabled()
        }

        func updateConfirmEnabled() {
            guard let alert = alert,
                  alert.actions.count > 1 else { return }

            let value = alert.textFields?.first?.text ?? ""

            alert.actions[1].isEnabled =
                !requiresNonEmptyText ||
                !value.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
        }

        func finish(confirm: Bool) {
            if let value = alert?.textFields?.first?.text {
                text?.wrappedValue = value
            }

            alert = nil

            if confirm {
                onConfirm?()
            } else {
                onCancel?()
            }

            isPresented?.wrappedValue = false
        }
    }
}

extension View {
    @ViewBuilder
    func ios14TextInputAlert(
        title: String,
        isPresented: Binding<Bool>,
        text: Binding<String>,
        placeholder: String,
        confirmTitle: String,
        cancelTitle: String,
        message: String? = nil,
        requiresNonEmptyText: Bool = false,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void = {}
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.alert(title, isPresented: isPresented) {
                TextField(placeholder, text: text)

                Button(confirmTitle) {
                    onConfirm()
                }
                .disabled(
                    requiresNonEmptyText &&
                    text.wrappedValue.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                )

                Button(cancelTitle, role: .cancel) {
                    onCancel()
                }
            } message: {
                if let message = message {
                    Text(message)
                }
            }
        } else {
            self.background(
                IOS14UIKitTextInputAlert(
                    isPresented: isPresented,
                    text: text,
                    title: title,
                    message: message,
                    placeholder: placeholder,
                    confirmTitle: confirmTitle,
                    cancelTitle: cancelTitle,
                    requiresNonEmptyText: requiresNonEmptyText,
                    onConfirm: onConfirm,
                    onCancel: onCancel
                )
                .frame(width: 0, height: 0)
            )
        }
    }
}