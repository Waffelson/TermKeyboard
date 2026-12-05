import UIKit

enum LayoutID: CaseIterable { case en, ru, sym }

enum Arrow { case left, up, down, right }

enum ModState { case off, once, locked }

enum KeyKind: Equatable {
    case char(String)
    case shift, backspace, ctrl, tab, enter, space
    case toSymbols, toLetters, globe
    case arrow(Arrow)
}

struct KeySpec {
    var kind: KeyKind
    var label: String = ""
    var symbol: String? = nil      // имя SF Symbol
    var weight: CGFloat = 1        // относительная ширина в ряду
    var shortcut: String? = nil    // латинская буква для Ctrl-комбинаций (для RU раскладки)
    var longPress: String? = nil   // что вставить при долгом нажатии

    var isSpecial: Bool {
        switch kind {
        case .char, .space: return false
        default: return true
        }
    }

    var isRepeatable: Bool {
        switch kind {
        case .backspace, .arrow: return true
        default: return false
        }
    }
}

/// Все раскладки имеют ровно 7 рядов -> высота никогда не меняется при переключении.
enum Layouts {

    // MARK: helpers

    private static func chars(_ s: String,
                              shortcuts: String? = nil,
                              long: [Character: String] = [:]) -> [KeySpec] {
        let sc = shortcuts.map { Array($0) }
        return Array(s).enumerated().map { i, c in
            KeySpec(kind: .char(String(c)),
                    label: String(c),
                    shortcut: sc.map { String($0[i]) },
                    longPress: long[c])
        }
    }

    private static func key(_ kind: KeyKind, _ label: String = "",
                            symbol: String? = nil, w: CGFloat = 1) -> KeySpec {
        KeySpec(kind: kind, label: label, symbol: symbol, weight: w)
    }

    private static func weighted(_ k: KeySpec, _ w: CGFloat) -> KeySpec {
        var k = k
        k.weight = w
        return k
    }

    private static var digits: [KeySpec] { chars("1234567890") }

    private static var backspace: (CGFloat) -> KeySpec {
        { key(.backspace, symbol: "delete.left", w: $0) }
    }

    /// Ряд 6: ctrl, /, ← ↑ ↓ →  (общий для всех раскладок)
    private static var ctrlRow: [KeySpec] {
        [
            key(.ctrl, "ctrl", w: 2),
            weighted(chars("/")[0], 2),
            key(.arrow(.left), symbol: "arrow.left", w: 1.5),
            key(.arrow(.up), symbol: "arrow.up", w: 1.5),
            key(.arrow(.down), symbol: "arrow.down", w: 1.5),
            key(.arrow(.right), symbol: "arrow.right", w: 1.5),
        ]
    }

    /// Ряд 7: 123 | globe | ? | , | space | . | enter
    private static func bottom(symbols: Bool) -> [KeySpec] {
        [
            symbols ? key(.toLetters, "ABC", w: 1.6) : key(.toSymbols, "123!#()", w: 1.6),
            key(.globe, symbol: "globe", w: 1),
            chars("?")[0],
            chars(",")[0],
            KeySpec(kind: .space, label: "EN", weight: 4),
            chars(".")[0],
            key(.enter, symbol: "return", w: 1.6),
        ]
    }

    // MARK: layouts

    static func rows(_ id: LayoutID) -> [[KeySpec]] {
        switch id {
        case .en:
            return [
                digits,
                chars("qwertyuiop"),
                chars("asdfghjkl", long: ["h": "_"]) + chars("'"),
                [key(.shift, symbol: "shift", w: 1.5)]
                    + chars("zxcvbnm", long: ["c": "-"])
                    + [backspace(1.5)],
                [key(.tab, "Tab", w: 1.6)] + chars("~|\\-_=").map { weighted($0, 1.4) },
                ctrlRow,
                bottom(symbols: false),
            ]

        case .ru:
            return [
                digits,
                chars("йцукенгшщз", shortcuts: "qwertyuiop"),
                chars("фывапролдж", shortcuts: "asdfghjkl;"),
                [key(.shift, symbol: "shift", w: 1.5)]
                    + chars("ячсмитьбю", shortcuts: "zxcvbnm,."),
                chars("ё!-эхъ").map { weighted($0, 1.25) } + [backspace(2.5)],
                ctrlRow,
                bottom(symbols: false),
            ]

        case .sym:
            return [
                digits,
                chars("@#$%&*()\"'"),
                chars("-_=+[]{}<>"),
                chars("~`\\|^:;!?") + [backspace(1.5)],
                [key(.tab, "Tab", w: 1.6)] + chars("/₽€£¥№§°").map { weighted($0, 1.1) },
                ctrlRow,
                bottom(symbols: true),
            ]
        }
    }
}
