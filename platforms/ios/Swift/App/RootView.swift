// RootView.swift — Root view switching between menu and game
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI
import UIKit
import GameController

private struct RootControllerAlertCommandListener: View {
    @ObservedObject var observationHub = ObservationHub.shared
    let controllerInput: MenuControllerInputRouter
    let onCommand: (MenuControllerCommand) -> Void

    var body: some View {
        let _ = Crumb.body(#fileID)
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChangeCompat(of: controllerInput.latestEvent) { _, event in
                guard let event,
                      event.captureOwner
                        == MenuControllerNavigationCaptureOwner.rootAlert else {
                    return
                }
                onCommand(event.command)
            }
    }
}

/// Shows RootView's prompts in a window above the main one. The window lives only
/// while a prompt is up and never becomes key, so controller events still reach
/// the main window's event host.
private struct RootAlertWindow: UIViewRepresentable {
    @ObservedObject var observationHub = ObservationHub.shared
    let content: AnyView?

    func makeUIView(context: Context) -> RootAlertWindowAnchor {
        RootAlertWindowAnchor()
    }

    func updateUIView(_ anchor: RootAlertWindowAnchor, context: Context) {
        anchor.show(content.map { AnyView($0.environment(\.self, context.environment)) })
    }

    static func dismantleUIView(_ anchor: RootAlertWindowAnchor, coordinator: ()) {
        anchor.show(nil)
    }
}

private final class RootAlertWindowAnchor: UIView {
    private var alertWindow: UIWindow?
    private var content: AnyView?

    func show(_ content: AnyView?) {
        self.content = content
        update()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        update()
    }

    private func update() {
        guard let content else {
            alertWindow?.isHidden = true
            alertWindow = nil
            return
        }
        if let host = alertWindow?.rootViewController as? ARMSX2HostingController<AnyView> {
            host.rootView = content
            return
        }
        guard let scene = window?.windowScene else { return }
        let host = ARMSX2HostingController(rootView: content)
        host.view.backgroundColor = .clear
        host.view.accessibilityViewIsModal = true
        let alertWindow = UIWindow(windowScene: scene)
        alertWindow.windowLevel = .alert
        alertWindow.rootViewController = host
        alertWindow.isHidden = false
        self.alertWindow = alertWindow
    }
}

private enum RootControllerAlertKind: Equatable {
    case fileImport
    case bios
    case restartVM
    case jitInitial
    case jitFinal
    case navigationMode(MenuNavigationInputMode)
    case libraryExport
    case prompt(UUID)

    /// Shown over gameplay too, not only on the menu screens.
    var showsOverGameplay: Bool {
        switch self {
        case .navigationMode, .prompt: true
        default: false
        }
    }
}

struct RootView: View {
    @ObservedObject var observationHub = ObservationHub.shared
    @State private var appState = AppState.shared
    @State private var session = GameSession.shared
    @State private var settings = SettingsStore.shared
    @State private var frameRates = UIFrameRateSettings.shared
    @State private var fileImporter = FileImportHandler.shared
    @State private var showBootSplash = !GameSession.shared.automaticGameStartupPending
    @State private var showNoJITFinalConfirmation = false
    @State private var rootControllerAlertSelection = 0
    @State private var menuControllerInput = MenuControllerInputRouter()
    @State private var bootSplashInputReleaseTask: Task<Void, Never>?
    @State private var presentedGameplayHelpSessionID: UUID?
    // Theme/background renderer changes are allowed to rebuild MenuTabView,
    // but they must never reset the selected tab or discard a pushed Settings
    // destination. Keep both routing values above that reactive subtree.
    @State private var selectedMenuTab = 0
    @State private var settingsMenuNavigationPath: [SettingsPane] = []
    @StateObject private var gameplayHelpBanner =
        TransientBannerController<UUID>(defaultDisplayDuration: 7.0)
    // The background layer observes renderer state directly. Keeping only the
    // host reference here prevents snapshot/visibility publications from
    // invalidating the complete menu hierarchy.
    @State private var backgroundHost = PersistentMenuBackgroundHost()

    private var menuScreenActive: Bool {
        if case .menu = appState.currentScreen {
            return true
        }
        return false
    }

    private var mainAudioInterfaceActive: Bool {
        menuPresentationActive || session.gameplayLaunchTransition != nil
    }

    private var menuPresentationActive: Bool {
        // Keep library layout, covers and dynamic background
        // rendering out of the intro's first-frame presentation transaction.
        menuScreenActive && !showBootSplash && !session.automaticGameStartupPending
    }

    var body: some View {
        let _ = Crumb.body(#fileID)
        lifecycleContent
            .modifier(RootAppearanceEnvironment())
    }

    private var baseContent: some View {
        ZStack {
            // Menu backdrop only: over gameplay it shows near white in the top safe area
            // portrait leaves for the Dynamic Island. Same condition as the layer below so
            // the two cannot drift apart.
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()
                .opacity(
                    menuPresentationActive ||
                    session.gameplayLaunchBackgroundVisible ? 1 : 0
                )

            // Do not construct the library or its renderer for direct startup.
            // The same host still survives ordinary tab changes.
if !ProcessInfo.processInfo.isOperatingSystemAtLeast(
    OperatingSystemVersion(majorVersion: 17, minorVersion: 0, patchVersion: 0)
), menuPresentationActive {
    StaticMenuBackground()
}
            if #available(iOS 17.0, *), menuPresentationActive || session.gameplayLaunchTransition != nil {
                PersistentMenuBackgroundLayer(host: backgroundHost)
                    .opacity(
                        menuPresentationActive ||
                        session.gameplayLaunchBackgroundVisible ? 1 : 0
                    )
                    .zIndex(
                        appState.currentScreen == .playing &&
                        session.gameplayLaunchTransition != nil ? 80 : 0
                    )
            }

            // Keep the menu hierarchy alive for the launch transition so the
            // library fades behind the live SwiftUI card instead of vanishing
            // on the same update that starts the VM.
            if menuPresentationActive || session.gameplayLaunchTransition != nil {
                MenuTabView(
                    backgroundHost: backgroundHost,
                    controllerInput: menuControllerInput,
                    selectedTab: $selectedMenuTab,
                    settingsNavigationPath: $settingsMenuNavigationPath
                )
                    .opacity(menuScreenActive && !ThemeGalleryStore.shared.isPreviewing ? 1 : 0)
                    .animation(
                        .easeOut(duration: 0.34),
                        value: menuScreenActive
                    )
                    .allowsHitTesting(menuScreenActive)
                    .accessibilityHidden(!menuScreenActive)
                    .zIndex(
                        session.gameplayLaunchTransition == nil ? 1 : 85
                    )
            }

            if case .playing = appState.currentScreen {
                if session.isEmulationOnlyMode &&
                    !session.emulationOnlyPresentation.showsQuickMenu {
                    EmulationOnlyGameView()
                } else {
                    GameScreenView(
                        showsGameplayControllerShortcutHelp:
                            gameplayHelpBanner.content != nil
                                && menuControllerInput.hasConnectedController
                    )
                }
            }

            if let transition = session.gameplayLaunchTransition {
                GameplayLaunchOverlay(
                    transition: transition,
                    onBeginAudioFade: { duration in
                        MenuAudioPackManager.shared
                            .finishGameLaunchWithBackgroundFade(
                                duration: duration
                            )
                    },
                    onRevealGameplay: {
                        session.revealGameplayLaunchControls()
                    },
                    onComplete: {
                        session.completeGameplayLaunchTransition(id: transition.id)
                    }
                )
                .zIndex(90)
            }

            if gameplayHelpBanner.content != nil,
               appState.currentScreen == .playing,
               session.gameplayLaunchTransition == nil,
               !showBootSplash,
               session.isEmulationOnlyMode,
               menuControllerInput.hasConnectedController,
               !session.emulationOnlyPresentation.showsQuickMenu {
                GameplayControllerShortcutHelpOverlay(
                    settings: settings,
                    controllerInput: menuControllerInput
                )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(75)
            }

            if showBootSplash {
                BootSplashView {
                    finishBootSplash()
                }
                .transition(.opacity)
                .zIndex(100)
            }

            if session.automaticGameStartupPending {
                ZStack {
                    Color.black.ignoresSafeArea()
                    ProgressView(settings.localized("Starting Last Game…"))
                        .accentColor(settings.appearance.controllerNavigationAccentColor)
                }
                .zIndex(100)
            }
        }
        // A sheet from the pause menu covers every layer of this view, so the
        // prompts get a window of their own.
        .ios14Background {
            RootAlertWindow(content: rootControllerAlert)
        }
        .environment(\.locale, settings.appLanguage == .system ? .autoupdatingCurrent : Locale(identifier: settings.appLanguage.bcp47Code))
        .environment(\.layoutDirection, settings.localizedLayoutDirection)
        .environment(\.clearLiquidGlassUIEnabled, settings.appearance.clearLiquidGlassUI)
        .environment(\.menuControllerInputRouter, menuControllerInput)
#if !targetEnvironment(macCatalyst)
        .ios14Background {
            NativeMenuTouchInputObserver(
                observesTouchActions:
                    !menuControllerInput.isControllerNavigationEnabled,
                blocksUnderlyingTouches:
                    menuControllerInput.isMenuActive
                        && menuControllerInput.isControllerNavigationEnabled
                        && menuControllerInput.pendingNavigationModeSwitchRequest == nil
                        && frameRates.asksBeforeTouchNavigation,
                onTouch: {
                    menuControllerInput.noteTouchInput()
                },
                onTap: {
                    MenuAudioPackManager.shared.playTouchNavigation()
                    menuControllerInput.playTouchHaptics(.activate)
                },
                onBack: {
                    MenuAudioPackManager.shared.playEvent(.return)
                    menuControllerInput.playTouchHaptics(.back)
                },
                onToggle: { isOn in
                    MenuAudioPackManager.shared.playTouchToggle(isOn: isOn)
                    menuControllerInput.playTouchHaptics(.toggle(isOn: isOn))
                },
                onContextMenu: {
                    MenuAudioPackManager.shared.playTouchContextMenu()
                    menuControllerInput.playTouchHaptics(.contextMenu)
                },
                onEmptySpaceLongPress: { step in
                    menuControllerInput.requestThemePresetChangeFromTouch(
                        step: step
                    )
                }
            )
            .frame(width: 0, height: 0)
        }
#endif
        .statusBarHidden(
            showBootSplash
                ? settings.appearance.hideIntroStatusBar
                : (menuScreenActive && settings.appearance.hideMenuStatusBar)
        )
    }

    private var lifecycleContent: some View {
        baseContent
        .modifier(RootLifecycleModifier(
            showBootSplash: showBootSplash,
            menuScreenActive: menuScreenActive,
            mainAudioInterfaceActive: mainAudioInterfaceActive,
            menuControllerInput: menuControllerInput,
            backgroundHost: backgroundHost,
            finishBootSplash: finishBootSplash,
            scheduleGameplayControllerHelpIfReady: scheduleGameplayControllerHelpIfReady,
            handleMenuScreenActiveChange: handleMenuScreenActiveChange
        ))
        .onChangeCompat(of: activeControllerAlertKind, initial: true) { previous, kind in
            rootControllerAlertSelection = 0
            updateRootAlertNavigationCapture(isPresented: kind != nil)
            guard let kind, kind != previous else { return }
            // The sound belongs to the modal transition, not a hidden row under it.
            // Import handlers often play the toast too; the audio coalescer drops repeats.
            switch kind {
            case .fileImport, .bios, .restartVM, .libraryExport:
                MenuAudioPackManager.shared.playEvent(.uiToast)
            case .jitInitial, .jitFinal:
                break
            case .navigationMode, .prompt:
                MenuAudioPackManager.shared.playEvent(.uiToast)
            }
        }
        .onChangeCompat(
            of: session.pendingJITGameBoot != nil,
            initial: true
        ) { _, isPresented in
            guard isPresented else { return }
            presentNoJITWarningEffects()
        }
        .onDisappear {
            bootSplashInputReleaseTask?.cancel()
            bootSplashInputReleaseTask = nil
            MenuAudioPackManager.shared.setMainInterfaceActive(false)
            MenuAudioPackManager.shared.setApplicationActive(false)
            menuControllerInput.stop()
            gameplayHelpBanner.clear()
        }
    }

    @MainActor
    private func finishBootSplash() {
        guard showBootSplash else { return }
        NotificationCenter.default.post(
            name: BootSplashView.stopPlaybackForAudioHandoff,
            object: nil
        )
        withAnimation(.easeOut(duration: 0.2)) {
            showBootSplash = false
        }
        Task { @MainActor in
            // Keep the status bar out of the splash fade, then apply the menu
            // preference once the intro has actually left the hierarchy.
            try? await IOS15Sleep.milliseconds(220)
            guard !Task.isCancelled,
                  !showBootSplash,
                  appState.currentScreen == .menu else { return }
            appState.hideStatusBar = settings.appearance.hideMenuStatusBar
        }
        scheduleGameplayControllerHelpIfReady()

        bootSplashInputReleaseTask?.cancel()
        bootSplashInputReleaseTask = Task { @MainActor in
            // Keep consuming the press which dismissed the movie until UIKit
            // has completed the splash transition. Otherwise the same Cross
            // edge can reach the already-mounted game library underneath.
            try? await IOS15Sleep.milliseconds(400)
            guard !Task.isCancelled else { return }
            menuControllerInput.setLaunchInputInterceptor(nil)
            bootSplashInputReleaseTask = nil
        }

        // The opacity transition retains the boot AVPlayer for its full
        // duration. Wait until it is gone before claiming the audio session.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 240_000_000)
            guard !Task.isCancelled else { return }
            MenuAudioPackManager.shared.introDidFinish()
        }
    }

    private var rootControllerAlert: AnyView? {
        guard let kind = activeControllerAlertKind,
              menuScreenActive || kind.showsOverGameplay else { return nil }
        return AnyView(
            ControllerNavigationAlert(
                title: controllerAlertTitle(for: kind),
                message: controllerAlertMessage(for: kind),
                actions: controllerAlertActions(for: kind),
                selectedIndex: rootControllerAlertSelection,
                onSelect: { index in
                    selectControllerAlertAction(index, kind: kind)
                },
                onDismiss: {
                    dismissControllerAlert(kind)
                }
            )
            .ios14Overlay {
                RootControllerAlertCommandListener(
                    controllerInput: menuControllerInput,
                    onCommand: { command in
                        handleControllerAlertCommand(command, kind: kind)
                    }
                )
            }
        )
    }

    private var activeControllerAlertKind: RootControllerAlertKind? {
        if let request = menuControllerInput.pendingNavigationModeSwitchRequest {
            return .navigationMode(request.mode)
        }
        if let request = ControllerPrompt.shared.request {
            return .prompt(request.id)
        }
        if session.pendingJITGameBoot != nil {
            return showNoJITFinalConfirmation ? .jitFinal : .jitInitial
        }
        if session.pendingRestartGame != nil { return .restartVM }
        if fileImporter.showImportAlert { return .fileImport }
        if session.bootDisclaimerMessage != nil { return .bios }
        if appState.pendingLibraryExport != nil { return .libraryExport }
        return nil
    }

    private func handleMenuScreenActiveChange(_ active: Bool) {
        menuControllerInput.setMenuActive(active)
        guard active else {
            scheduleGameplayControllerHelpIfReady()
            return
        }
        if !showBootSplash {
            appState.hideStatusBar = settings.appearance.hideMenuStatusBar
        }
        gameplayHelpBanner.clear()
        updateRootAlertNavigationCapture(
            isPresented: activeControllerAlertKind != nil
        )
    }

    private func scheduleGameplayControllerHelpIfReady() {
        Task { @MainActor in
            // Coalesce AppState's session, screen, and launch-transition
            // publications before deciding whether gameplay is actually visible.
            await Task.yield()
            guard !showBootSplash,
                  appState.currentScreen == .playing,
                  session.gameplayLaunchTransition == nil,
                  menuControllerInput.hasConnectedController,
                  GCController.controllers().contains(where: {
                      $0.extendedGamepad != nil
                  }),
                  let sessionID = session.emulationSessionID,
                  sessionID != presentedGameplayHelpSessionID else {
                return
            }
            presentedGameplayHelpSessionID = sessionID
            gameplayHelpBanner.present(sessionID, displayDuration: 7.0)
        }
    }

    private func updateRootAlertNavigationCapture(isPresented: Bool) {
        if isPresented {
            // Import completion follows a touch-owned document picker. Restore
            // controller presentation before the modal claims its input so OK
            // is visibly selected as soon as the alert appears.
            menuControllerInput.claimPresentedNavigationFocus()
        }
        menuControllerInput.setNavigationCaptured(
            isPresented,
            owner: MenuControllerNavigationCaptureOwner.rootAlert,
            priority: 1_000
        )
    }

    private func controllerAlertTitle(
        for kind: RootControllerAlertKind
    ) -> String {
        switch kind {
        case .fileImport: settings.localized("File Import")
        case .bios: settings.localized(session.bootDisclaimerTitle)
        case .restartVM: settings.localized("Restart game?")
        case .jitInitial, .jitFinal:
            "⚠️ \(settings.localized("JIT Access Not Detected"))"
        case .navigationMode(.controller):
            settings.localized("Use Controller Navigation?")
        case .navigationMode(.touch):
            settings.localized("Use Touch Navigation?")
        case .libraryExport:
            settings.localized("Send your game library?")
        case .prompt:
            ControllerPrompt.shared.request?.title ?? ""
        }
    }

    private func controllerAlertMessage(
        for kind: RootControllerAlertKind
    ) -> String {
        switch kind {
        case .fileImport:
            settings.localized(fileImporter.lastImportMessage ?? "")
        case .bios:
            settings.localized(
                session.bootDisclaimerMessage ?? "BIOS not yet imported."
            )
        case .restartVM:
            "\(settings.localized("VM is currently running."))\n\(settings.localized("Shut down and start")) \(((session.pendingRestartGame ?? "") as NSString).lastPathComponent)?"
        case .jitInitial:
            settings.localized(
                "JIT access is not available. Match the StikDebug script to the JIT Script setting in Emulator settings."
            )
        case .jitFinal:
            settings.localized(
                "Are you sure you want to continue?\nJIT access is required for 60 FPS.\n\nEXPECT TOO LOW PERFORMANCE.\nPROCEED AT YOUR OWN RISK!"
            )
        case .navigationMode(.controller):
            settings.localized(
                "Controller navigation will replace touch navigation and load controller focus only for the active screen."
            )
        case .navigationMode(.touch):
            settings.localized(
                "Touch navigation will release controller focus and unload its inactive focus and scroll resources."
            )
        case .libraryExport:
            String(
                format: settings.localized(
                    "A link is asking for the name, serial and CRC of every game you have.\nSend that list to %@?"
                ),
                URL(string: appState.pendingLibraryExport ?? "")?.host
                    ?? appState.pendingLibraryExport ?? ""
            )
        case .prompt:
            ControllerPrompt.shared.request?.message ?? ""
        }
    }

    private func controllerAlertActions(
        for kind: RootControllerAlertKind
    ) -> [ControllerNavigationAlertAction] {
        switch kind {
        case .prompt:
            (ControllerPrompt.shared.request?.actions ?? []).enumerated().map {
                .init(
                    id: "prompt.\($0.offset)",
                    title: $0.element.title,
                    isDestructive: $0.element.isDestructive
                )
            }
        case .fileImport, .bios:
            [.init(id: "ok", title: settings.localized("OK"))]
        case .restartVM:
            [
                .init(id: "cancel", title: settings.localized("Cancel")),
                .init(
                    id: "restart",
                    title: settings.localized("Restart"),
                    isDestructive: true
                ),
            ]
        case .jitInitial, .jitFinal:
            [
                .init(id: "cancel", title: settings.localized("Cancel")),
                .init(
                    id: "continue",
                    title: settings.localized("Continue"),
                    isDestructive: true
                ),
            ]
        case .navigationMode:
            [
                .init(id: "ok", title: settings.localized("OK")),
                .init(id: "cancel", title: settings.localized("Cancel")),
                .init(
                    id: "do-not-ask-again",
                    title: settings.localized("Do Not Ask Again")
                ),
            ]
        case .libraryExport:
            [
                .init(id: "cancel", title: settings.localized("Cancel")),
                .init(
                    id: "send",
                    title: settings.localized("Send"),
                    isDestructive: true
                ),
            ]
        }
    }

    private func handleControllerAlertCommand(
        _ command: MenuControllerCommand,
        kind: RootControllerAlertKind
    ) {
        guard activeControllerAlertKind == kind else { return }
        switch command {
        case .activate:
            selectControllerAlertAction(
                rootControllerAlertSelection,
                kind: kind
            )
        case .back:
            dismissControllerAlert(kind)
        case .up, .upLeft, .left, .downLeft:
            moveControllerAlertSelection(by: -1, kind: kind, command: command)
        case .upRight, .right, .downRight, .down:
            moveControllerAlertSelection(by: 1, kind: kind, command: command)
        case .toggleFavorite, .showContextMenu,
             .previousTab, .nextTab:
            menuControllerInput.playFeedback(.boundary)
        }
    }

    private func moveControllerAlertSelection(
        by offset: Int,
        kind: RootControllerAlertKind,
        command: MenuControllerCommand
    ) {
        let actions = controllerAlertActions(for: kind)
        guard !actions.isEmpty else { return }
        let next = min(
            max(rootControllerAlertSelection + offset, actions.startIndex),
            actions.index(before: actions.endIndex)
        )
        guard next != rootControllerAlertSelection else {
            menuControllerInput.playFeedback(.boundary)
            return
        }
        rootControllerAlertSelection = next
        menuControllerInput.playFeedback(.move(command))
    }

    private func selectControllerAlertAction(
        _ index: Int,
        kind: RootControllerAlertKind
    ) {
        guard controllerAlertActions(for: kind).indices.contains(index),
              activeControllerAlertKind == kind else { return }
        switch kind {
        case .fileImport, .bios:
            closeControllerAlert(kind, feedback: .activate)
        case .restartVM:
            if index == 0 {
                session.pendingRestartGame = nil
                menuControllerInput.playFeedback(.back)
            } else {
                if let game = session.pendingRestartGame {
                    session.shutdownAndBoot(isoName: game)
                }
                session.pendingRestartGame = nil
                menuControllerInput.playFeedback(.activate)
            }
        case .jitInitial:
            if index == 0 {
                session.cancelPendingJITGameBoot()
                menuControllerInput.playFeedback(.back)
            } else {
                rootControllerAlertSelection = 0
                showNoJITFinalConfirmation = true
                menuControllerInput.playFeedback(.activate)
            }
        case .jitFinal:
            showNoJITFinalConfirmation = false
            if index == 0 {
                session.cancelPendingJITGameBoot()
                menuControllerInput.playFeedback(.back)
            } else {
                session.continuePendingJITGameBoot()
                menuControllerInput.playFeedback(.activate)
            }
        case .navigationMode(let mode):
            if index == 1 {
                menuControllerInput.cancelNavigationModeSwitch(mode)
                menuControllerInput.playFeedback(.back)
            } else {
                menuControllerInput.acceptNavigationModeSwitch(
                    mode,
                    doNotAskAgain: index == 2
                )
                menuControllerInput.playFeedback(.activate)
                if mode == .controller {
                    restoreControllerFocusAfterModeHandoff()
                }
            }
        case .libraryExport:
            if index == 1, let callback = appState.pendingLibraryExport {
                ARMSX2DeepLinkHandler.performLibraryExport(callback: callback)
            }
            appState.pendingLibraryExport = nil
            menuControllerInput.playFeedback(index == 1 ? .activate : .back)
        case .prompt:
            let cancels = ControllerPrompt.shared.request?.actions[index].isCancel == true
            ControllerPrompt.shared.answer(index)
            menuControllerInput.playFeedback(cancels ? .back : .activate)
        }
    }

    private func restoreControllerFocusAfterModeHandoff() {
        Task { @MainActor in
            // Controller probes are intentionally absent while touch owns the
            // screen. Give SwiftUI one mounting turn, then use the router's
            // mount-aware entry request rather than polling for rows.
            await Task.yield()
            guard menuControllerInput.isControllerNavigationEnabled else {
                return
            }
            if selectedMenuTab == 0 {
                menuControllerInput.requestLibraryEntry(preferLast: true)
            } else {
                _ = menuControllerInput.requestNavigationSessionEntry(
                    preferLast: true,
                    matchingScopePrefix: selectedMenuTab == 1
                        ? "menu.bios"
                        : "settings."
                )
            }
        }
    }

    private func dismissControllerAlert(_ kind: RootControllerAlertKind) {
        guard activeControllerAlertKind == kind else { return }
        switch kind {
        case .fileImport, .bios, .restartVM, .libraryExport:
            closeControllerAlert(kind, feedback: .back)
        case .jitInitial, .jitFinal:
            showNoJITFinalConfirmation = false
            session.cancelPendingJITGameBoot()
            menuControllerInput.playFeedback(.back)
        case .navigationMode(let mode):
            menuControllerInput.cancelNavigationModeSwitch(mode)
            menuControllerInput.playFeedback(.back)
        case .prompt:
            ControllerPrompt.shared.answer(nil)
            menuControllerInput.playFeedback(.back)
        }
    }

    private func closeControllerAlert(
        _ kind: RootControllerAlertKind,
        feedback: MenuControllerFeedback
    ) {
        guard activeControllerAlertKind == kind else { return }
        switch kind {
        case .fileImport:
            fileImporter.showImportAlert = false
        case .bios:
            session.bootDisclaimerMessage = nil
        case .restartVM:
            session.pendingRestartGame = nil
        case .jitInitial, .jitFinal:
            showNoJITFinalConfirmation = false
            session.cancelPendingJITGameBoot()
        case .navigationMode(let mode):
            menuControllerInput.cancelNavigationModeSwitch(mode)
        case .libraryExport:
            appState.pendingLibraryExport = nil
        case .prompt:
            ControllerPrompt.shared.answer(nil)
        }
        menuControllerInput.playFeedback(feedback)
    }

    private func presentNoJITWarningEffects() {
        MenuAudioPackManager.shared.playEvent(.noJIT)
        settings.appearance.applyAutomaticNoJITAppearanceIfEligible()
    }
}

// MARK: - Static menu background for iOS < 17
private let staticMenuBackgroundImage: UIImage? = {
    guard let data = Data(base64Encoded: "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") else { return nil }
    return UIImage(data: data)
}()

private struct StaticMenuBackground: View {
    var body: some View {
        let _ = Crumb.body(#fileID)
        if let image = staticMenuBackgroundImage {
            GeometryReader { geo in
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .onAppear { UITableView.appearance().backgroundColor = .clear }
            .background(LegacyContainerClearer())
        }
    }
}

/// True where the static XMB image replaces the iOS 17+ dynamic background.
let legacyStaticBackgroundActive: Bool = !ProcessInfo.processInfo.isOperatingSystemAtLeast(
    OperatingSystemVersion(majorVersion: 17, minorVersion: 0, patchVersion: 0)
)

// MARK: - iOS < 17: make UIKit containers transparent so the static background shows
private struct LegacyContainerClearer: UIViewRepresentable {
    func makeUIView(context: Context) -> ClearerView { ClearerView() }
    func updateUIView(_ view: ClearerView, context: Context) { view.scheduleClear() }

    final class ClearerView: UIView {
        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            scheduleClear()
        }

        private var looping = false

        func scheduleClear() {
            guard !looping else { return }
            looping = true
            tick()
        }

        private func tick() {
            guard window != nil else { looping = false; return }
            clearContainers()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.tick()
            }
        }

        private func clearContainers() {
            guard let root = window?.rootViewController?.view else { return }
            walk(root, isRoot: true)
        }

        private func walk(_ view: UIView, isRoot: Bool) {
            if !isRoot, view !== self {
                let name = NSStringFromClass(type(of: view))
                let targets = [
                    "UINavigationTransitionView", "UIViewControllerWrapperView",
                    "UILayoutContainerView", "UITableViewWrapperView",
                    "UITableView", "HostingView",
                ]
                if targets.contains(where: { name.contains($0) }) {
                    view.backgroundColor = .clear
                }
            }
            for sub in view.subviews { walk(sub, isRoot: false) }
        }
    }
}
