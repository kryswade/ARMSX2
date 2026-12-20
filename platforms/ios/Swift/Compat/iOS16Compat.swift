// iOS16Compat.swift — back-port layer so the SwiftUI frontend runs on iOS 16
// SPDX-License-Identifier: GPL-3.0+
//
//  * @Observable classes are now ObservableObject classes whose observable
//    stored properties use @Tracked. Every converted class (except the few
//    high-frequency ones that keep their own publisher) shares the publisher of
//    ObservationHub, and every view that reads them observes the hub, keeping
//    Observation's "read anything, get updated" behaviour (nested objects too).
//  * The *Compat modifiers call the real API on iOS 16.4/17/18 and fall back
//    on older systems.

import Combine
import SwiftUI
import UIKit

// MARK: - Observation back-port

final class ObservationHub: ObservableObject, @unchecked Sendable {
    static let shared = ObservationHub()
    let objectWillChange = ObservableObjectPublisher()
    private init() {}
}

@propertyWrapper
struct Tracked<Value> {
    var storage: Value

    init(wrappedValue: Value) {
        storage = wrappedValue
    }

    @available(*, unavailable, message: "@Tracked can only be used inside a class")
    var wrappedValue: Value {
        get { fatalError() }
        set { fatalError() }
    }

    static subscript<Owner: ObservableObject>(
        _enclosingInstance owner: Owner,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<Owner, Value>,
        storage storageKeyPath: ReferenceWritableKeyPath<Owner, Tracked<Value>>
    ) -> Value where Owner.ObjectWillChangePublisher == ObservableObjectPublisher {
        get { owner[keyPath: storageKeyPath].storage }
        set {
            if #available(iOS 16.0, *) {
                if !trackedValuesEqual(owner[keyPath: storageKeyPath].storage, newValue) {
                    owner.objectWillChange.send()
                }
                owner[keyPath: storageKeyPath].storage = newValue
            } else {
                // iOS < 16: no `any Equatable` dynamic cast, and no synchronous publish
                // while the control that wrote the value is still updating.
                if legacyTrackedEqual(owner[keyPath: storageKeyPath].storage, newValue) { return }
                let crumbName = "\(wrappedKeyPath)"
                Crumb.mark("set " + crumbName)
                owner[keyPath: storageKeyPath].storage = newValue
                Crumb.mark("stored " + crumbName)
                nonisolated(unsafe) let publisher = owner.objectWillChange
                DispatchQueue.main.async {
                    Crumb.mark("publish " + crumbName)
                    if Crumb.enabled { Crumb.bodyTrailArmed = true }
                    publisher.send()
                    Crumb.mark("published #" + String(Crumb.bump()))
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { Crumb.bodyTrailArmed = false }
                }
            }
        }
    }
}

private func trackedValuesEqual<V>(_ lhs: V, _ rhs: V) -> Bool {
    guard let equatable = lhs as? any Equatable else { return false }
    return equatable.trackedIsEqual(to: rhs)
}

private extension Equatable {
    func trackedIsEqual(to other: Any) -> Bool {
        guard let other = other as? Self else { return false }
        return self == other
    }
}

/// Replacement for `Bindable(object).property` (iOS 17).
@MainActor
func BindableCompat<Object: ObservableObject>(_ object: Object) -> ObservedObject<Object>.Wrapper {
    ObservedObject(wrappedValue: object).projectedValue
}

// MARK: - onChange(of:initial:_:) (iOS 17)

extension View {
    @ViewBuilder
    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void
    ) -> some View {
        if #available(iOS 17.0, *) {
            onChange(of: value, initial: initial, action)
        } else {
            modifier(LegacyOnChangeModifier(value: value, initial: initial, action: action))
        }
    }

    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping () -> Void
    ) -> some View {
        onChangeCompat(of: value, initial: initial) { _, _ in action() }
    }
}

private struct LegacyOnChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    @State private var previous: V?

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard previous == nil else { return }
                previous = value
                if initial { action(value, value) }
            }
            .onChange(of: value) { newValue in
                let oldValue = previous ?? newValue
                previous = newValue
                action(oldValue, newValue)
            }
    }
}

// MARK: - Layout / scroll / focus / presentation modifiers

enum ContentMarginPlacementCompat {
    case automatic, scrollContent, scrollIndicators

    @available(iOS 17.0, *)
    var native: ContentMarginPlacement {
        switch self {
        case .automatic: return .automatic
        case .scrollContent: return .scrollContent
        case .scrollIndicators: return .scrollIndicators
        }
    }
}

enum ScrollBounceBehaviorCompat {
    case automatic, always, basedOnSize

    @available(iOS 16.4, *)
    var native: ScrollBounceBehavior {
        switch self {
        case .automatic: return .automatic
        case .always: return .always
        case .basedOnSize: return .basedOnSize
        }
    }
}

enum ButtonRepeatBehaviorCompat {
    case automatic, enabled, disabled

    @available(iOS 17.0, *)
    var native: ButtonRepeatBehavior {
        switch self {
        case .automatic: return .automatic
        case .enabled: return .enabled
        case .disabled: return .disabled
        }
    }
}

extension View {
    @ViewBuilder
    func contentMarginsCompat(
        _ edges: Edge.Set = .all,
        _ length: CGFloat?,
        for placement: ContentMarginPlacementCompat = .automatic
    ) -> some View {
        if #available(iOS 17.0, *) {
            contentMargins(edges, length, for: placement.native)
        } else {
            self
        }
    }

    @ViewBuilder
    func scrollTargetLayoutCompat() -> some View {
        if #available(iOS 17.0, *) { scrollTargetLayout() } else { self }
    }

    @ViewBuilder
    func focusEffectDisabledCompat() -> some View {
        if #available(iOS 17.0, *) { focusEffectDisabled() } else { self }
    }

    @ViewBuilder
    func focusableCompat(_ isFocusable: Bool) -> some View {
        if #available(iOS 17.0, *) { focusable(isFocusable) } else { self }
    }

    @ViewBuilder
    func buttonBorderShapeCircleCompat() -> some View {
        if #available(iOS 17.0, *) { buttonBorderShape(.circle) } else if #available(iOS 15.0, *) { buttonBorderShape(.capsule) } else { self }
    }

    @ViewBuilder
    func listSectionSpacingCompat(_ spacing: CGFloat) -> some View {
        if #available(iOS 17.0, *) { listSectionSpacing(spacing) } else { self }
    }

    @ViewBuilder
    func containerBackgroundNavigationCompat<S: ShapeStyle>(_ style: S) -> some View {
        if #available(iOS 18.0, *) { containerBackground(style, for: .navigation) } else { self }
    }

    /// iOS 16.4. On 16.0–16.3 the sheet keeps the system background.
    @ViewBuilder
    func presentationBackgroundCompat<S: ShapeStyle>(_ style: S) -> some View {
        if #available(iOS 16.4, *) { presentationBackground(style) } else { self }
    }

    /// iOS 16.4. Earlier systems use the default bounce.
    @ViewBuilder
    func scrollBounceBehaviorCompat(_ behavior: ScrollBounceBehaviorCompat, axes: Axis.Set = [.vertical]) -> some View {
        if #available(iOS 16.4, *) { scrollBounceBehavior(behavior.native, axes: axes) } else { self }
    }

    /// iOS 17. Earlier systems do not auto-repeat a held button.
    @ViewBuilder
    func buttonRepeatBehaviorCompat(_ behavior: ButtonRepeatBehaviorCompat) -> some View {
        if #available(iOS 17.0, *) { buttonRepeatBehavior(behavior.native) } else { self }
    }

    @ViewBuilder
    func navigationDestinationCompat<D: Hashable, C: View>(
        item: Binding<D?>,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View {
        if #available(iOS 17.0, *) {
            navigationDestination(
                item: item,
                destination: destination
            )
        } else if #available(iOS 16.0, *) {
            navigationDestination(
                isPresented: Binding(
                    get: { item.wrappedValue != nil },
                    set: {
                        if !$0 {
                            item.wrappedValue = nil
                        }
                    }
                )
            ) {
                if let value = item.wrappedValue {
                    destination(value)
                }
            }
        } else {
            ios14Background {
            NavigationLink(
                    destination: Group {
                        if let value = item.wrappedValue {
                            destination(value)
                        }
                    },
                    isActive: Binding(
                        get: { item.wrappedValue != nil },
                        set: {
                            if !$0 {
                                item.wrappedValue = nil
                            }
                        }
                    )
                ) {
                    EmptyView()
                }
                .hidden()
            }
        }
    }

    @ViewBuilder
    func symbolReplaceTransitionCompat() -> some View {
        if #available(iOS 17.0, *) { contentTransition(.symbolEffect(.replace)) } else { self }
    }

    @ViewBuilder
    func symbolBounceCompat<V: Equatable>(value: V) -> some View {
        if #available(iOS 17.0, *) {
            contentTransition(.symbolEffect)
                .symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }
}

// MARK: - Shape fill + stroke (iOS 17 chaining)

extension Shape {
    /// `.fill(a).stroke(b, lineWidth:)` is iOS 17; draw the stroke over the fill instead.
    func fillAndStrokeCompat<F: ShapeStyle, S: ShapeStyle>(
        _ fillStyle: F,
        stroke strokeStyle: S,
        lineWidth: CGFloat = 1
    ) -> some View {
        ZStack {
            self.fill(fillStyle)
            self.stroke(strokeStyle, lineWidth: lineWidth)
        }
    }
}

// MARK: - Animations (iOS 17)

extension Animation {
    static func smoothCompat(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .smooth(duration: duration, extraBounce: extraBounce)
        }
        return .spring(response: duration, dampingFraction: max(0.4, 1 - extraBounce))
    }

    static func snappyCompat(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .snappy(duration: duration, extraBounce: extraBounce)
        }
        return .spring(response: duration, dampingFraction: max(0.4, 0.85 - extraBounce))
    }

    static func springCompat(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double = 0) -> Animation {
        if #available(iOS 17.0, *) {
            return .spring(duration: duration, bounce: bounce, blendDuration: blendDuration)
        }
        return .spring(response: duration, dampingFraction: max(0.1, 1 - bounce), blendDuration: blendDuration)
    }
}

// MARK: - ContentUnavailableView (iOS 17)

struct ContentUnavailableViewCompat: View {
    private let title: Text
    private let systemImage: String
    private let description: Text?

    init(_ titleKey: LocalizedStringKey, systemImage: String, description: Text? = nil) {
        self.title = Text(titleKey)
        self.systemImage = systemImage
        self.description = description
    }

    @_disfavoredOverload
    init<S: StringProtocol>(_ title: S, systemImage: String, description: Text? = nil) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        if #available(iOS 17.0, *) {
            ContentUnavailableView {
                Label { title } icon: { Image(systemName: systemImage) }
            } description: {
                if let description { description }
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 44))
                    .ios14ForegroundColor(Color.secondary)
                title
                    .font(.title2.bold())
                if let description {
                    description
                        .font(.callout)
                        .ios14ForegroundColor(Color.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Last step of a settings write, kept so a crash can be located after relaunch.
enum Crumb {
    nonisolated(unsafe) static var enabled = false
    nonisolated(unsafe) static var publishCount = 0
    static func bump() -> Int { publishCount += 1; return publishCount }
    private static let key = "ARMSX2.crumb.last"
    static let previous: String = UserDefaults.standard.string(forKey: key) ?? "-"

    nonisolated(unsafe) static var bodyTrailArmed = false
    nonisolated(unsafe) private static var trail: [String] = []
    private static let trailKey = "ARMSX2.crumb.trail"
    static let previousTrail: String = UserDefaults.standard.string(forKey: trailKey) ?? "-"

    static func body(_ file: String) {
        guard enabled, bodyTrailArmed else { return }
        let name = file.split(separator: "/").last.map(String.init) ?? file
        trail.append(name.replacingOccurrences(of: ".swift", with: ""))
        if trail.count > 10 { trail.removeFirst() }
        UserDefaults.standard.set(trail.joined(separator: " > "), forKey: trailKey)
        UserDefaults.standard.synchronize()
    }

    static func mark(_ text: String) {
        guard enabled else { return }
        _ = previous
        UserDefaults.standard.set(text, forKey: key)
        UserDefaults.standard.synchronize()
    }
}

/// iOS < 16 stand-in for `trackedValuesEqual`. The `any Equatable` cast is not reliable
/// there, so an unchanged write would publish and redraw every view each time.
func legacyTrackedEqual<V>(_ lhs: V, _ rhs: V) -> Bool {
    switch (lhs as Any, rhs as Any) {
    case let (l as Bool, r as Bool): return l == r
    case let (l as Int, r as Int): return l == r
    case let (l as UInt, r as UInt): return l == r
    case let (l as Double, r as Double): return l == r
    case let (l as Float, r as Float): return l == r
    case let (l as CGFloat, r as CGFloat): return l == r
    case let (l as String, r as String): return l == r
    default: break
    }
    if type(of: lhs) is AnyObject.Type { return false }
    return String(reflecting: lhs) == String(reflecting: rhs)
}
