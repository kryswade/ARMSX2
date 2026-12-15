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
        } else {
            NavigationView {
                IOS15SettingsNavigationLevel(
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

            if path.count > level {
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
}