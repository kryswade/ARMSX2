import SwiftUI

private struct IOS14RefreshableModifier: ViewModifier {
    let action: () async -> Void
    @State private var isRefreshing = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 15.0, *) {
            content.refreshable {
                await action()
            }
        } else {
            VStack(spacing: 0) {
                HStack {
                    Spacer()

                    Button {
                        guard !isRefreshing else { return }

                        isRefreshing = true

                        Task {
                            await action()
                            isRefreshing = false
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if isRefreshing {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }

                            Text("Refresh")
                        }
                    }
                    .disabled(isRefreshing)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }

                content
            }
        }
    }
}

extension View {
    func ios14Refreshable(
        action: @escaping () async -> Void
    ) -> some View {
        modifier(IOS14RefreshableModifier(action: action))
    }
}