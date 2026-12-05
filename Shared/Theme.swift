import UIKit

enum ThemeID: String, CaseIterable, Identifiable {
    case light, dark, amoled

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "Светлая"
        case .dark: return "Тёмная"
        case .amoled: return "AMOLED"
        }
    }
}

struct Theme {
    let background: UIColor      // фон и «щели» между клавишами
    let key: UIColor             // обычные клавиши
    let special: UIColor         // служебные клавиши
    let pressed: UIColor         // обычная клавиша нажата
    let specialPressed: UIColor  // служебная клавиша нажата
    let text: UIColor
    let active: UIColor          // shift / ctrl включены
    let activeText: UIColor

    static func make(_ id: ThemeID) -> Theme {
        switch id {
        case .light:
            return Theme(background: UIColor(hex: 0xD3D6DB),
                         key: UIColor(hex: 0xFFFFFF),
                         special: UIColor(hex: 0xB4B9C2),
                         pressed: UIColor(hex: 0xD9DCE1),
                         specialPressed: UIColor(hex: 0x9EA4AE),
                         text: UIColor(hex: 0x000000),
                         active: UIColor(hex: 0x007AFF),
                         activeText: UIColor(hex: 0xFFFFFF))
        case .dark:
            return Theme(background: UIColor(hex: 0x1B1B1D),
                         key: UIColor(hex: 0x3B3B3E),
                         special: UIColor(hex: 0x2A2A2D),
                         pressed: UIColor(hex: 0x5A5A5E),
                         specialPressed: UIColor(hex: 0x48484C),
                         text: UIColor(hex: 0xFFFFFF),
                         active: UIColor(hex: 0x0A84FF),
                         activeText: UIColor(hex: 0xFFFFFF))
        case .amoled:
            // Фон строго #000000, кнопки тёмно-серые (не чёрные)
            return Theme(background: UIColor(hex: 0x000000),
                         key: UIColor(hex: 0x1C1C1E),
                         special: UIColor(hex: 0x111113),
                         pressed: UIColor(hex: 0x3A3A3C),
                         specialPressed: UIColor(hex: 0x2A2A2C),
                         text: UIColor(hex: 0xE6E6E6),
                         active: UIColor(hex: 0x0B63CE),
                         activeText: UIColor(hex: 0xFFFFFF))
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
