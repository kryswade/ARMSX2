import UIKit

extension UIImage {
    func ios14PreparingForDisplay() -> UIImage {
        if #available(iOS 15.0, *) {
            return preparingForDisplay() ?? self
        } else {
            return self
        }
    }
}