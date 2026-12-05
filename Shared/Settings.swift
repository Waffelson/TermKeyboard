import UIKit

/// Настройки, общие для приложения и клавиатуры (через App Group).
/// ВАЖНО: замените appGroup на свой идентификатор (и в .entitlements обоих таргетов).
enum Settings {
    static let fallbackGroup = "group.com.example.termkeyboard"

    /// Sideloader-ы (AltStore, iloader и т.п.) часто переименовывают App Group при подписи.
    /// Поэтому берём реальное имя группы из embedded.mobileprovision самого приложения;
    /// если профиля нет (симулятор) — используем fallbackGroup.
    static let appGroup: String = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)),
              start.lowerBound < end.upperBound else { return fallbackGroup }
        let xml = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: xml, options: [], format: nil) as? [String: Any],
              let ent = plist["Entitlements"] as? [String: Any],
              let groups = ent["com.apple.security.application-groups"] as? [String],
              let g = groups.first(where: { $0.hasPrefix("group.") && !$0.contains("*") })
        else { return fallbackGroup }
        return g
    }()

    enum Key {
        static let theme = "theme"
        static let height = "height"
        static let longPress = "longPressMs"
        static let language = "language"
    }

    static let heightRange: ClosedRange<Double> = 180...460
    static let longPressRange: ClosedRange<Double> = 150...600

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static var theme: ThemeID {
        ThemeID(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .dark
    }

    static var height: CGFloat {
        let v = defaults.object(forKey: Key.height) as? Double ?? 290
        return CGFloat(min(max(v, heightRange.lowerBound), heightRange.upperBound))
    }

    static var longPressMs: Double {
        defaults.object(forKey: Key.longPress) as? Double ?? 280
    }

    static var language: String {
        get { defaults.string(forKey: Key.language) ?? "en" }
        set { defaults.set(newValue, forKey: Key.language) }
    }
}
