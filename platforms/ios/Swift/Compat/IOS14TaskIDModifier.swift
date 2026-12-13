import SwiftUI

@MainActor
struct IOS14TaskIDModifier<ID: Equatable>: ViewModifier {

    let id: ID
    let priority: TaskPriority
    let action: @MainActor () async -> Void

    @State private var runningTask: Task<Void, Never>?
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                isVisible = true
                restart()
            }
            .onChange(of: id) { _ in
                guard isVisible else { return }
                restart()
            }
            .onDisappear {
                isVisible = false
                runningTask?.cancel()
                runningTask = nil
            }
    }

    private func restart() {
        runningTask?.cancel()

        runningTask = Task(priority: priority) {
            guard !Task.isCancelled else { return }
            await action()
        }
    }
}

extension View {

    @ViewBuilder
    func ios14Task<ID: Equatable>(
        id: ID,
        priority: TaskPriority = .userInitiated,
        _ action: @escaping @MainActor () async -> Void
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.task(id: id, priority: priority) {
                await action()
            }
        } else {
            self.modifier(
                IOS14TaskIDModifier(
                    id: id,
                    priority: priority,
                    action: action
                )
            )
        }
    }
}