import SwiftUI

// Navigation compatibility for iOS 15.2+

struct IOS15SettingsNavigation<Root: View, Detail: View>: View {

    @Binding var path: [SettingsPane]

    let root: () -> Root
    let detail: (SettingsPane) -> Detail

    init(
        path: Binding<[SettingsPane]>,
        @ViewBuilder root: @escaping () -> Root,
        @ViewBuilder detail: @escaping (SettingsPane) -> Detail
    ) {
        self._path = path
        self.root = root
        self.detail = detail
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(path: $path) {
                root()
                    .navigationDestination(for: SettingsPane.self) { pane in
                        detail(pane)
                    }
            }
        } else if #available(iOS 15.0, *) {
    NavigationView {
        IOS15SettingsNavigationLevel(
            path: $path,
            level: 0,
            root: root,
            detail: detail
        )
    }
    .navigationViewStyle(.stack)
} else {
    NavigationView {
        IOS14SettingsNavigationLevel(
            path: $path,
            level: 0,
            root: root,
            detail: detail
        )
    }
    .navigationViewStyle(.stack)
}
    }
}

private struct IOS15SettingsNavigationLevel<
    Root: View,
    Detail: View
>: View {

    @Binding var path: [SettingsPane]

    let level: Int
    let root: () -> Root
    let detail: (SettingsPane) -> Detail

    private var isNextLevelActive: Binding<Bool> {
        Binding(
            get: {
                path.count > level
            },
            set: { active in
                if !active && path.count > level {
                    path.removeSubrange(level...)
                }
            }
        )
    }

    var body: some View {
        ZStack {
            if level == 0 {
                root()
            } else if path.indices.contains(level - 1) {
                detail(path[level - 1])
            }

            NavigationLink(
    destination: IOS15SettingsNavigationLevel(
        path: $path,
        level: level + 1,
        root: root,
        detail: detail
    ),
    isActive: isNextLevelActive
) {
    EmptyView()
}
.hidden()
        }
    }
}

@available(iOS, introduced: 14.0)
private struct IOS14SettingsNavigationLevel<
    Root: View,
    Detail: View
>: View {

    @Binding var path: [SettingsPane]

    let level: Int
    let root: () -> Root
    let detail: (SettingsPane) -> Detail

    @State private var isActive = false
    @State private var presentedPane: SettingsPane?

    private var navigationBinding: Binding<Bool> {
        Binding(
            get: {
                isActive
            },
            set: { active in
                guard isActive != active else { return }

                isActive = active

                if !active {
                    let expectedPane = presentedPane

                    DispatchQueue.main.async {
                        guard path.count > level else { return }
                        guard path[level] == expectedPane else { return }
                        guard !isActive else { return }

                        path.removeSubrange(level...)
                    }
                }
            }
        )
    }

    private func synchronizeNavigation() {
        let nextPane: SettingsPane? =
            path.indices.contains(level) ? path[level] : nil

        if let nextPane {
            presentedPane = nextPane

            if !isActive {
                DispatchQueue.main.async {
                    guard path.indices.contains(level) else { return }
                    guard path[level] == nextPane else { return }

                    isActive = true
                }
            }
        } else {
            isActive = false
            presentedPane = nil
        }
    }

    var body: some View {
        ZStack {
            if level == 0 {
                root()
            } else if let presentedPane {
                detail(presentedPane)
            }

            NavigationLink(
                destination: IOS14SettingsNavigationLevel(
                    path: $path,
                    level: level + 1,
                    root: root,
                    detail: detail
                ),
                isActive: navigationBinding
            ) {
                EmptyView()
            }
            .hidden()
        }
        .onAppear {
            synchronizeNavigation()
        }
        .onChange(of: path) { _ in
            synchronizeNavigation()
        }
    }
}
