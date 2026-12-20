// ShaderSettingsView.swift — the RetroArch shader chain as its own settings page
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI

struct ShaderSettingsView: View {
    @ObservedObject var observationHub = ObservationHub.shared
    @State private var settings = SettingsStore.shared
    @Environment(\.menuControllerInputRouter) private var controllerInput
    @Environment(\.menuBackgroundHost) private var backgroundHost
    @State private var selectedCategoryID = "shaders"
    @State private var detailPresented = false
    @State private var controllerTargetOrder: [String] = []
    @State private var ownsFrozenBackground = false

    var body: some View {
        let _ = Crumb.body(#fileID)
        ShaderWorkspaceView(
            enabled: $settings.shaderChainEnabled,
            presetRef: $settings.shaderChainPresetRef,
            settings: settings,
            controllerInput: controllerInput,
            savesToRunningGame: false,
            onLivePreviewChange: nil,
            selectedCategoryID: $selectedCategoryID,
            detailPresented: $detailPresented,
            reportedControllerTargetOrder: $controllerTargetOrder
        )
        .controllerAccessibilityTargetOrder(effectiveControllerTargetOrder)
        .navigationTitle(settings.localized("Shaders"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(detailPresented)
        .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
            if detailPresented {
                    Button {
                        detailPresented = false
                    } label: {
                        Label(
                            settings.localized("Back"),
                            systemImage: "chevron.left"
                        )
                    }
                    .controllerAccessibilityActionTarget(
                        id: "shader-settings.back",
                        label: settings.localized("Back")
                    ) {
                        detailPresented = false
                    }
                }
            }
        }
        .animation(.smoothCompat(duration: 0.28), value: controllerTargetOrder)
        .onAppear {
            guard !ownsFrozenBackground else { return }
            ownsFrozenBackground = true
            backgroundHost?.beginFrozenPresentation()
        }
        .onDisappear {
            guard ownsFrozenBackground else { return }
            ownsFrozenBackground = false
            backgroundHost?.endFrozenPresentation()
        }
    }

    private var effectiveControllerTargetOrder: [String] {
        (detailPresented ? ["shader-settings.back"] : [])
            + controllerTargetOrder
    }
}
