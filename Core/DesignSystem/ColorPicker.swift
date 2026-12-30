import SwiftUI

extension RGB {
    var tint: Color {
        get { Color(red: red, green: green, blue: blue) }
        set {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            if UIColor(newValue).getRed(&red, green: &green, blue: &blue, alpha: nil) {
                self = RGB(red: red, green: green, blue: blue)
            }
        }
    }
}
