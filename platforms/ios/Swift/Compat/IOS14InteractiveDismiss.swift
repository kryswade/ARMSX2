import SwiftUI
import UIKit

private struct IOS14DismissGuard: UIViewControllerRepresentable {
    let disabled: Bool

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(
        _ controller: UIViewController,
        context: Context
    ) {
        context.coordinator.disabled = disabled
        context.coordinator.controller = controller

        DispatchQueue.main.async { [weak coordinator = context.coordinator] in
            coordinator?.apply()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        weak var controller: UIViewController?
        var disabled = false

        func apply() {
            guard let controller = controller else { return }

            var current: UIViewController? = controller

            while let candidate = current {
                if candidate.presentingViewController != nil {
                    candidate.isModalInPresentation = disabled
                    return
                }

                current = candidate.parent
            }
        }
    }
}

extension View {
    @ViewBuilder
    func ios14InteractiveDismissDisabled(
        _ disabled: Bool = true
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.interactiveDismissDisabled(disabled)
        } else {
            self.background(
                IOS14DismissGuard(disabled: disabled)
                    .frame(width: 0, height: 0)
            )
        }
    }
}