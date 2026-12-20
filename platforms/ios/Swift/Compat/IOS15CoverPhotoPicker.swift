import SwiftUI
import PhotosUI

struct IOS15CoverPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool
    let onData: (Data?) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.modifier(
                ModernCoverPhotoPicker(
                    isPresented: $isPresented,
                    onData: onData
                )
            )
        } else {
            content.ios14Sheet(isPresented: $isPresented) {
                IOS15PhotoPicker { data in
                    isPresented = false
                    onData(data)
                }
            }
        }
    }
}

@available(iOS 16.0, *)
private struct ModernCoverPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool
    let onData: (Data?) -> Void

    @State private var selectedItem: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: $isPresented,
                selection: $selectedItem,
                matching: .images
            )
            .onChange(of: selectedItem) { item in
                guard let item else { return }

                selectedItem = nil

                Task {
                    let data = try? await item.loadTransferable(
                        type: Data.self
                    )

                    await MainActor.run {
                        onData(data)
                    }
                }
            }
    }
}