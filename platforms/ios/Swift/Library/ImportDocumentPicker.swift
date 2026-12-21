// SPDX-License-Identifier: GPL-3.0+

import Foundation
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ImportDocumentPicker: UIViewControllerRepresentable {
    @ObservedObject var observationHub = ObservationHub.shared
    let allowedContentTypes: [UTType]
    let allowsMultipleSelection: Bool
    let asCopy: Bool
    let onComplete: (Result<[URL], Error>) -> Void

    init(
        allowedContentTypes: [UTType] = [],
        allowsMultipleSelection: Bool,
        asCopy: Bool = true,
        onComplete: @escaping (Result<[URL], Error>) -> Void
    ) {
        self.allowedContentTypes = allowedContentTypes
        self.allowsMultipleSelection = allowsMultipleSelection
        self.asCopy = asCopy
        self.onComplete = onComplete
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onComplete: onComplete)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowedContentTypes, asCopy: asCopy)
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let onComplete: (Result<[URL], Error>) -> Void

        init(onComplete: @escaping (Result<[URL], Error>) -> Void) {
            self.onComplete = onComplete
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onComplete(.success(urls))
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onComplete(.failure(CocoaError(.userCancelled)))
        }
    }
}

// MARK: - iOS < 15 modal presentation
// SwiftUI .sheet / .fullScreenCover stay silent on iOS 14 in this app (import pickers, pad editor).
// Present from UIKit instead, the way the BIOS page already does.

private struct IOS14ModalPresenterRepresentable: UIViewRepresentable {
    let isPresented: Bool
    let fullScreen: Bool
    let onDismiss: () -> Void
    let stillWanted: () -> Bool
    let content: () -> AnyView?
    var transparent: Bool = false
    var userDismiss: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onDismiss = onDismiss
        coordinator.fullScreen = fullScreen
        coordinator.transparent = transparent
        coordinator.userDismiss = userDismiss
        coordinator.stillWanted = stillWanted
        guard isPresented, let body = content() else {
            coordinator.desired = false
            coordinator.dismiss()
            return
        }
        let root = AnyView(body.environment(\.self, context.environment))
        coordinator.desired = true
        if let host = coordinator.host {
            host.rootView = root
        } else {
            coordinator.pendingRoot = root
            coordinator.schedulePresent(from: view)
        }
    }

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) {
        coordinator.desired = false
        coordinator.dismiss(animated: false, notify: false)
    }

    @MainActor
    final class Coordinator: NSObject, UIAdaptivePresentationControllerDelegate {
        var host: UIHostingController<AnyView>?
        var pendingRoot: AnyView?
        var desired = false
        var scheduled = false
        var fullScreen = false
        var transparent = false
        var userDismiss: (() -> Void)?
        var presentedWhilePlaying = false
        var onDismiss: () -> Void = {}
        var stillWanted: () -> Bool = { true }
        var watcher: Timer?

        func schedulePresent(from view: UIView) {
            guard !scheduled else { return }
            scheduled = true
            Task { @MainActor [weak self, weak view] in
                await Task.yield()
                guard let self else { return }
                self.scheduled = false
                guard self.desired, self.host == nil,
                      let root = self.pendingRoot,
                      let view,
                      let presenter = Self.topController(from: view) else { return }
                let controller = UIHostingController(rootView: root)
                controller.modalPresentationStyle = self.transparent ? .overFullScreen : (self.fullScreen ? .fullScreen : .pageSheet)
                controller.view.backgroundColor = self.transparent ? .clear : .systemBackground
                controller.presentationController?.delegate = self
                self.host = controller
                presenter.present(controller, animated: true)
                self.presentedWhilePlaying = AppState.shared.currentScreen == .playing
                self.startWatching()
            }
        }

        func startWatching() {
            watcher?.invalidate()
            watcher = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.host != nil else { return }
                    let gameStarted = self.transparent && !self.presentedWhilePlaying
                        && AppState.shared.currentScreen == .playing
                    if gameStarted {
                        self.desired = false
                        self.dismiss(notify: false)
                        self.onDismiss()
                    } else if !self.stillWanted() {
                        self.desired = false
                        self.dismiss()
                    }
                }
            }
        }

        func dismiss(animated: Bool = true, notify: Bool = true) {
            watcher?.invalidate()
            watcher = nil
            guard let controller = host else { return }
            host = nil
            pendingRoot = nil
            controller.dismiss(animated: animated) { [weak self] in
                guard notify else { return }
                Task { @MainActor in self?.userDismiss?() }
            }
        }

        func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
            watcher?.invalidate()
            watcher = nil
            host = nil
            desired = false
            onDismiss()
            userDismiss?()
        }

        private static func topController(from view: UIView) -> UIViewController? {
            var top = view.window?.rootViewController
                ?? UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .first(where: { $0.activationState == .foregroundActive })?
                    .windows.first(where: { $0.isKeyWindow })?.rootViewController
            while let presented = top?.presentedViewController { top = presented }
            return top
        }
    }
}

extension View {
    @ViewBuilder
    func ios14Sheet<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            sheet(isPresented: isPresented, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: isPresented.wrappedValue,
                fullScreen: false,
                onDismiss: { isPresented.wrappedValue = false },
                stillWanted: { isPresented.wrappedValue },
                content: { AnyView(content()) }
            ))
        }
    }

    @ViewBuilder
    func ios14Sheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            sheet(item: item, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: item.wrappedValue != nil,
                fullScreen: false,
                onDismiss: { item.wrappedValue = nil },
                stillWanted: { item.wrappedValue != nil },
                content: { item.wrappedValue.map { AnyView(content($0)) } }
            ))
        }
    }

    @ViewBuilder
    func ios14FullScreenCover<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            fullScreenCover(isPresented: isPresented, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: isPresented.wrappedValue,
                fullScreen: true,
                onDismiss: { isPresented.wrappedValue = false },
                stillWanted: { isPresented.wrappedValue },
                content: { AnyView(content()) }
            ))
        }
    }
}

extension View {
    @ViewBuilder
    func ios14FullScreenCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            fullScreenCover(item: item, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: item.wrappedValue != nil,
                fullScreen: true,
                onDismiss: { item.wrappedValue = nil },
                stillWanted: { item.wrappedValue != nil },
                content: { item.wrappedValue.map { AnyView(content($0)) } },
                transparent: true
            ))
        }
    }
}

// MARK: - iOS < 15: forms with onDismiss, and transparent covers
extension View {
    @ViewBuilder
    func ios14Sheet<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)?,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            sheet(isPresented: isPresented, onDismiss: onDismiss, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: isPresented.wrappedValue,
                fullScreen: false,
                onDismiss: { isPresented.wrappedValue = false },
                stillWanted: { isPresented.wrappedValue },
                content: { AnyView(content()) },
                userDismiss: onDismiss
            ))
        }
    }

    @ViewBuilder
    func ios14Sheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)?,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            sheet(item: item, onDismiss: onDismiss, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: item.wrappedValue != nil,
                fullScreen: false,
                onDismiss: { item.wrappedValue = nil },
                stillWanted: { item.wrappedValue != nil },
                content: { item.wrappedValue.map { AnyView(content($0)) } },
                userDismiss: onDismiss
            ))
        }
    }

    @ViewBuilder
    func ios14FullScreenCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)?,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            fullScreenCover(item: item, onDismiss: onDismiss, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: item.wrappedValue != nil,
                fullScreen: true,
                onDismiss: { item.wrappedValue = nil },
                stillWanted: { item.wrappedValue != nil },
                content: { item.wrappedValue.map { AnyView(content($0)) } },
                transparent: true,
                userDismiss: onDismiss
            ))
        }
    }

    @ViewBuilder
    func ios14TransparentCover<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if #available(iOS 15.0, *) {
            fullScreenCover(isPresented: isPresented, onDismiss: onDismiss, content: content)
        } else {
            background(IOS14ModalPresenter(
                isPresented: isPresented.wrappedValue,
                fullScreen: true,
                onDismiss: { isPresented.wrappedValue = false },
                stillWanted: { isPresented.wrappedValue },
                content: { AnyView(content()) },
                transparent: true,
                userDismiss: onDismiss
            ))
        }
    }
}

/// The presenter only anchors UIKit presentations. Zero size and no hit testing, so it can
/// never sit over the virtual pad or the Quick Menu button in an overlay host.
private struct IOS14ModalPresenter: View {
    let isPresented: Bool
    let fullScreen: Bool
    let onDismiss: () -> Void
    let stillWanted: () -> Bool
    let content: () -> AnyView?
    var transparent: Bool = false
    var userDismiss: (() -> Void)? = nil

    var body: some View {
        IOS14ModalPresenterRepresentable(
            isPresented: isPresented,
            fullScreen: fullScreen,
            onDismiss: onDismiss,
            stillWanted: stillWanted,
            content: content,
            transparent: transparent,
            userDismiss: userDismiss
        )
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
