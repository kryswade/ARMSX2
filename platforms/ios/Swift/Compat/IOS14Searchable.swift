import SwiftUI

extension View {
    @ViewBuilder
    func ios14Searchable(
        text: Binding<String>,
        prompt: String,
        alwaysVisible: Bool = true
    ) -> some View {
        if #available(iOS 15.0, *) {
            self.searchable(
                text: text,
                placement: .navigationBarDrawer(
                    displayMode: alwaysVisible ? .always : .automatic
                ),
                prompt: Text(prompt)
            )
        } else {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField(prompt, text: text)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    if !text.wrappedValue.isEmpty {
                        Button {
                            text.wrappedValue = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                self
            }
        }
    }
}