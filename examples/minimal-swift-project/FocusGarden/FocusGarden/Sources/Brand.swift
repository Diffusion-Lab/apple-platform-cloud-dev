import SwiftUI
import UIKit

extension Color {
    /// Fill for prominent buttons. White text on this colour clears 4.5:1 in
    /// both appearances (measured by the XCUITest contrast audit).
    static let brandButtonFill = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.10, green: 0.35, blue: 0.68, alpha: 1)
            : UIColor(red: 0.00, green: 0.27, blue: 0.56, alpha: 1)
    })

    /// Foreground tint for links and bordered buttons; clears contrast on
    /// system backgrounds in light and dark appearance.
    static let brandTint = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.55, green: 0.78, blue: 1.00, alpha: 1)
            : UIColor(red: 0.00, green: 0.27, blue: 0.56, alpha: 1)
    })
}
