import SwiftUI
import UIKit

enum AppTheme {
    private struct RGB {
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat
    }

    static let accent = adaptive(
        light: RGB(red: 0.059, green: 0.463, blue: 0.431), // #0F766E
        dark: RGB(red: 0.176, green: 0.831, blue: 0.749) // #2DD4BF
    )
    static let onAccent = adaptive(
        light: RGB(red: 1.0, green: 1.0, blue: 1.0), // #FFFFFF on #0F766E (5.4:1)
        dark: RGB(red: 0.016, green: 0.184, blue: 0.180) // #042F2E on #2DD4BF (10.8:1)
    )
    static let download = adaptive(
        light: RGB(red: 0.012, green: 0.412, blue: 0.631), // #0369A1
        dark: RGB(red: 0.220, green: 0.741, blue: 0.973) // #38BDF8
    )
    static let upload = adaptive(
        light: RGB(red: 0.016, green: 0.471, blue: 0.341), // #047857
        dark: RGB(red: 0.204, green: 0.827, blue: 0.600) // #34D399
    )
    static let latency = adaptive(
        light: RGB(red: 0.706, green: 0.325, blue: 0.035), // #B45309
        dark: RGB(red: 0.984, green: 0.749, blue: 0.141) // #FBBF24
    )
    static let failure = adaptive(
        light: RGB(red: 0.725, green: 0.110, blue: 0.110), // #B91C1C
        dark: RGB(red: 0.973, green: 0.443, blue: 0.443) // #F87171
    )

    private static func adaptive(light: RGB, dark: RGB) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        })
    }
}
