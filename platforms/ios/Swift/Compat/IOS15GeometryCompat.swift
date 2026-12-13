import SwiftUI

private struct IOS15GeometryPreference<Value: Equatable>: PreferenceKey {

    static var defaultValue: Value? {
        nil
    }

    static func reduce(
        value: inout Value?,
        nextValue: () -> Value?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

extension View {

    @ViewBuilder
    func ios15OnGeometryChange<Value: Equatable>(
        for type: Value.Type,
        of transform: @escaping (GeometryProxy) -> Value,
        action: @escaping (Value) -> Void
    ) -> some View {

        if #available(iOS 16.0, *) {

            self.onGeometryChange(
                for: type,
                of: transform,
                action: action
            )

        } else {

            self.ios14Background {
                GeometryReader { geometry in
                    Color.clear.preference(
                        key: IOS15GeometryPreference<Value>.self,
                        value: transform(geometry)
                    )
                }
            }
            .onPreferenceChange(
                IOS15GeometryPreference<Value>.self
            ) { value in
                if let value {
                    action(value)
                }
            }
        }
    }
}