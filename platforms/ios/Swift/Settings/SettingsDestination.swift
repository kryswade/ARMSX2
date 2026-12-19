// SettingsDestination.swift — the view behind each settings pane
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI

struct SettingsDestination: View {
    @ObservedObject var observationHub = ObservationHub.shared
    let pane: SettingsPane?
    @Environment(\.openSettingsPane) private var openSettingsPane

    var body: some View {
        if #available(iOS 15.0, *) {
            originalDestination
        } else {
            VStack(spacing: 20) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 40))

                Text(pane?.title ?? "Settings")
                    .font(.headline)

                Text("iOS 14 Navigation Test")
                    .font(.caption)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var originalDestination: some View {
        switch pane {
        case .language:
            LanguageSettingsView()
        case .appearance:
            AppearanceSettingsView()
        case .appIcon:
            AppIconSettingsView()
        case .emulator:
            EmulatorSettingsView()
        case .graphics:
            GraphicsSettingsView()
        case .shaders:
            ShaderSettingsView()
        case .texturePacks:
            TexturePacksView { TextureReplacementSettings() }
        case .framePacing:
            FramePacingSettingsView()
        case .audio:
            AudioSettingsView()
        case .network:
            NetworkSettingsView()
        case .memoryCards:
            MemoryCardSettingsView()
        case .storage:
            StorageSettingsView()
        case .diagnostics:
            DiagnosticsView()
        case .settingsPresets:
            SettingsPresetsView()
        case .retroAchievements:
            RetroAchievementsSettingsView()
        case .overlay:
            OverlaySettingsView()
        case .gameController:
            GamepadSettingsView(onOpenPane: openPane)
        case .controllerMacros:
            ControllerMacrosSettingsView()
        case .localMultiplayer:
            LocalMultiplayerSettingsView()
        case .virtualPad:
            VirtualPadSettingsView(onOpenPane: openPane)
        case .help:
            HelpView()
        case .licenses:
            LicenseView()
        case .skinBrowser:
            SkinBrowserView()
        case .speedhacks:
            SpeedhacksSettingsView()
        case .gameFixes:
            GameFixesSettingsView()
        case .cpu:
            CPUSettingsView()
        case .emulationOnly:
            EmulationOnlySettingsView()
        case .jitStatus:
            JITStatusSettingsView()
        case .graphicsScreen:
            GraphicsScreenSettingsView()
        case .graphicsQuality:
            GraphicsQualitySettingsView()
        case .upscalingHacks:
            UpscalingHacksSettingsView()
        case .hardwareFixes:
            HardwareFixesSettingsView()
        case .virtualPadSkins:
            VirtualPadSkinsPage()
        case .virtualPadButtons:
            VirtualPadButtonsPage()
        case .virtualPadDynamic:
            VirtualPadDynamicPage()
        case .menuSounds:
            MenuSoundsSettingsView()
        case .appearanceBackground:
            AppearanceBackgroundOptionsView()
        case .appearanceThemes:
            AppearanceMyThemesView()
        case .appearanceColours:
            AppearanceColoursView()
        case .appearanceGlass:
            AppearanceGlassView()
        case .appearanceNavigation:
            AppearanceNavigationView()
        case .none:
            VStack(spacing: 12) {
                Image(systemName: "gearshape")
                    .font(.system(size: 42))
                    .ios14ForegroundColor(Color.secondary)
                Text(SettingsStore.shared.localized("Select a setting"))
                    .font(.title2)
                    .fontWeight(.semibold)
                    .ios14ForegroundColor(Color.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func openPane(_ pane: SettingsPane) { openSettingsPane(pane, nil) }
}
