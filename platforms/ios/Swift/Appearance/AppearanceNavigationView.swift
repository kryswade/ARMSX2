// AppearanceNavigationView.swift — focus box, orbs and input switching
// SPDX-License-Identifier: GPL-3.0+

import SwiftUI

struct AppearanceNavigationView: View {
    @ObservedObject var observationHub = ObservationHub.shared
    @State private var settings = SettingsStore.shared
    @State private var presentedControllerColour: AppearanceSettingsView.PresentedControllerColour?

    var body: some View {
        let _ = Crumb.body(#fileID)
        SettingsForm(order: AppearanceSettingsView.navigationOrder) {
            AppearanceNavigationModeSections()
            AppearanceColourSections(part: .focus, presentedControllerColour: $presentedControllerColour)
        }
        .navigationTitle(settings.localized("Controller Navigation"))
        .navigationBarTitleDisplayMode(.inline)
        .appearanceCustomColourSheet($presentedControllerColour)
        .onDisappear {
            ThemeGalleryStore.shared.preserveCustomTheme(settings.appearance)
        }
    }
}
