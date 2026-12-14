import SwiftUI

// Compatibility modifiers for iOS 15.2+

enum IOS15ScrollIndicatorVisibility {
    case hidden
    case visible
}

enum IOS15PresentationSize {
    case medium
    case large
}

extension View {

    @ViewBuilder
    func ios15ScrollIndicators(
        _ visibility: IOS15ScrollIndicatorVisibility
    ) -> some View {
        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.scrollIndicators(.hidden)
            case .visible:
                self.scrollIndicators(.visible)
            }
        } else {
            self
        }
    }

    @ViewBuilder
    func ios15ScrollDisabled(_ disabled: Bool) -> some View {
        if #available(iOS 16.0, *) {
            self.scrollDisabled(disabled)
        } else {
            self
        }
    }

    @ViewBuilder
    func ios15PresentationDetents(
        _ sizes: [IOS15PresentationSize]
    ) -> some View {
        if #available(iOS 16.0, *) {
            let detents: Set<PresentationDetent> = Set(
                sizes.map { size in
                    switch size {
                    case .medium:
                        return .medium
                    case .large:
                        return .large
                    }
                }
            )

            self.presentationDetents(detents)
        } else {
            self
        }
    }
}

// MARK: - iOS 15 toolbar and system overlays

enum IOS15BarVisibility {
    case hidden
    case automatic
}

enum IOS15ToolbarPlacement {
    case navigationBar
}

extension View {

    @ViewBuilder
    func ios15ToolbarBackground(
        _ visibility: IOS15BarVisibility,
        for placement: IOS15ToolbarPlacement
    ) -> some View {
        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.toolbarBackground(
                    .hidden,
                    for: .navigationBar
                )
            case .automatic:
                self.toolbarBackground(
                    .automatic,
                    for: .navigationBar
                )
            }
        } else {
            self
        }
    }

    @ViewBuilder
    func ios15PersistentSystemOverlays(
        _ visibility: IOS15BarVisibility
    ) -> some View {
        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.persistentSystemOverlays(.hidden)
            case .automatic:
                self.persistentSystemOverlays(.automatic)
            }
        } else {
            self
        }
    }
}

// MARK: - iOS 15 scroll content background

enum IOS15ScrollBackgroundVisibility {
    case hidden
    case automatic
}

extension View {

    @ViewBuilder
    func ios15ScrollContentBackground(
        _ visibility: IOS15ScrollBackgroundVisibility
    ) -> some View {

        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.scrollContentBackground(.hidden)

            case .automatic:
                self.scrollContentBackground(.automatic)
            }
        } else {
            self
        }
    }
}

extension View {

    @ViewBuilder
    func ios15ToolbarVisibility(
        _ visibility: IOS15BarVisibility
    ) -> some View {
        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.toolbar(.hidden, for: .navigationBar)
            case .automatic:
                self.toolbar(.automatic, for: .navigationBar)
            }
        } else {
            self
        }
    }
}

// MARK: - iOS 15 content transitions

enum IOS15DragIndicatorVisibility {
    case hidden
    case visible
}

extension View {
    @ViewBuilder
    func ios15InterpolateContentTransition() -> some View {
        if #available(iOS 16.0, *) {
            self.contentTransition(.interpolate)
        } else {
            self
        }
    }

    @ViewBuilder
    func ios15NumericContentTransition(
        countsDown: Bool = false
    ) -> some View {
        if #available(iOS 16.0, *) {
            self.contentTransition(.numericText(countsDown: countsDown))
        } else {
            self
        }
    }

    @ViewBuilder
    func ios15PresentationDragIndicator(
        _ visibility: IOS15DragIndicatorVisibility
    ) -> some View {
        if #available(iOS 16.0, *) {
            switch visibility {
            case .hidden:
                self.presentationDragIndicator(.hidden)
            case .visible:
                self.presentationDragIndicator(.visible)
            }
        } else {
            self
        }
    }
}

extension View {
    @ViewBuilder
    func ios15ScrollDismissesKeyboard() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollDismissesKeyboard(.immediately)
        } else {
            self
        }
    }
}

extension View {
    @ViewBuilder
    func ios14ForegroundColor(_ color: Color) -> some View {
        if #available(iOS 15.0, *) {
            self.foregroundStyle(color)
        } else {
            self.foregroundColor(color)
        }
    }
}


extension View {
    @ViewBuilder
    func ios14TertiaryForeground() -> some View {
        if #available(iOS 15.0, *) {
            self.foregroundStyle(.tertiary)
        } else {
            self.foregroundColor(Color.secondary.opacity(0.7))
        }
    }
}


extension View {

    @ViewBuilder
    func ios14Overlay<Overlay: View>(
        alignment: Alignment = .center,
        @ViewBuilder content: () -> Overlay
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.overlay(alignment: alignment, content: content)
        } else {
            self.overlay(content(), alignment: alignment)
        }
    }

    @ViewBuilder
    func ios14Background<Background: View>(
        alignment: Alignment = .center,
        @ViewBuilder content: () -> Background
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.background(alignment: alignment, content: content)
        } else {
            self.background(content(), alignment: alignment)
        }
    }
}

extension View {
    @ViewBuilder
    func ios14Background<S: Shape>(
        _ color: Color,
        in shape: S
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.background(color, in: shape)
        } else {
            self.background(shape.fill(color))
        }
    }
}


extension View {
    @ViewBuilder
    func ios14MaterialBackground<S: Shape>(
        regular: Bool = false,
        in shape: S
    ) -> some View {
        if #available(iOS 15.0, *) {
            if regular {
                self.background(.regularMaterial, in: shape)
            } else {
                self.background(.ultraThinMaterial, in: shape)
            }
        } else {
            self.background(
                shape.fill(
                    Color(.secondarySystemBackground)
                        .opacity(regular ? 0.94 : 0.78)
                )
            )
        }
    }
}


enum IOS14ControlSize {
    case small
    case regular
    case large
}

extension View {
    @ViewBuilder
    func ios14ControlSize(_ size: IOS14ControlSize) -> some View {
        if #available(iOS 15.0, *) {
            switch size {
            case .small:
                self.controlSize(.small)
            case .regular:
                self.controlSize(.regular)
            case .large:
                self.controlSize(.large)
            }
        } else {
            self
        }
    }
}