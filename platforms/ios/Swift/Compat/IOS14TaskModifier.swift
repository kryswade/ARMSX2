import SwiftUI

struct IOS14TaskModifier: ViewModifier {

    let priority: TaskPriority
    let action: @Sendable () async -> Void

    @State private var runningTask: Task<Void, Never>?

    @ViewBuilder
    func body(content: Content) -> some View {

        if #available(iOS 15.0, *) {

            content.task(priority: priority) {
                await action()
            }

        } else {

            content
                .onAppear {
                    guard runningTask == nil else { return }

                    runningTask = Task(priority: priority) {
                        await action()
                    }
                }
                .onDisappear {
                    runningTask?.cancel()
                    runningTask = nil
                }
        }
    }
}

extension View {

    func ios14Task(
        priority: TaskPriority = .userInitiated,
        _ action: @escaping @Sendable () async -> Void
    ) -> some View {

        modifier(
            IOS14TaskModifier(
                priority: priority,
                action: action
            )
        )
    }
}