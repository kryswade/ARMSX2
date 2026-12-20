// AppearanceGlassView.swift — glass, library effects and status bar
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI

struct AppearanceGlassView: View {
    @ObservedObject var observationHub = ObservationHub.shared
    @State private var settings = SettingsStore.shared

    var body: some View {
        let _ = Crumb.body(#fileID)
        SettingsForm(order: AppearanceSettingsView.glassOrder) {
            AppearanceInterfaceSections()
        }
        .navigationTitle(settings.localized("Glass and Status Bar"))
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            ThemeGalleryStore.shared.preserveCustomTheme(settings.appearance)
        }
    }
}
