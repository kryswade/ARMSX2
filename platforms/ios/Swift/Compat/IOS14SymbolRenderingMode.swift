import SwiftUI

enum IOS14SymbolRenderingMode {
    case hierarchical
    case monochrome
}

extension View {
    @ViewBuilder
    func ios14SymbolRenderingMode(
        _ mode: IOS14SymbolRenderingMode
    ) -> some View {
        if #available(iOS 15.0, *) {
            switch mode {
            case .hierarchical:
                self.symbolRenderingMode(.hierarchical)
            case .monochrome:
                self.symbolRenderingMode(.monochrome)
            }
        } else {
            self
        }
    }
}