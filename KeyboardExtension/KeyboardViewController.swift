import UIKit

final class KeyboardViewController: UIInputViewController, KeyboardViewDelegate {

    private var kb: KeyboardView!
    private var heightConstraint: NSLayoutConstraint!

    private var language: LayoutID = .en      // .en или .ru
    private var layoutID: LayoutID = .en      // что показано сейчас (.en/.ru/.sym)

    private var shift = ModState.off
    private var ctrl = ModState.off
    private var lastShiftTap = Date.distantPast
    private var lastCtrlTap = Date.distantPast
    private var skipLongPress = false

    private var proxy: UITextDocumentProxy { textDocumentProxy }

    // MARK: lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        language = Settings.language == "ru" ? .ru : .en
        layoutID = language

        kb = KeyboardView(theme: Theme.make(Settings.theme))
        kb.delegate = self
        kb.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(kb)
        NSLayoutConstraint.activate([
            kb.topAnchor.constraint(equalTo: view.topAnchor),
            kb.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            kb.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            kb.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        // Фиксированная высота из настроек. Приоритет 999, чтобы не конфликтовать с системой.
        heightConstraint = view.heightAnchor.constraint(equalToConstant: Settings.height)
        heightConstraint.priority = UILayoutPriority(999)
        heightConstraint.isActive = true

        kb.showLayout(layoutID)
        kb.setLanguageLabel(language == .ru ? "RU" : "EN")
        reloadSettings()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadSettings()
    }

    private func reloadSettings() {
        kb.apply(theme: Theme.make(Settings.theme))
        kb.longPressDelay = Settings.longPressMs / 1000
        heightConstraint.constant = Settings.height
        kb.setGlobeVisible(needsInputModeSwitchKey)
    }

    // MARK: KeyboardViewDelegate

    func keyboard(_ keyboard: KeyboardView, didPress spec: KeySpec) {
        skipLongPress = false

        switch spec.kind {
        case .char(let s):
            typeChar(s, spec)

        case .space:
            proxy.insertText(" ")
            releaseCtrlIfOnce()

        case .enter:
            proxy.insertText("\n")
            releaseCtrlIfOnce()

        case .tab:
            proxy.insertText("\t")
            releaseCtrlIfOnce()

        case .backspace:
            if ctrl != .off {
                deleteWord()
                releaseCtrlIfOnce()
            } else {
                proxy.deleteBackward()
            }

        case .arrow(let a):
            moveCursor(a)
            releaseCtrlIfOnce()

        case .shift:
            setShift(nextState(shift, last: &lastShiftTap))

        case .ctrl:
            setCtrl(nextState(ctrl, last: &lastCtrlTap))

        case .toSymbols:
            layoutID = .sym
            kb.showLayout(.sym)

        case .toLetters:
            layoutID = language
            kb.showLayout(language)

        case .globe:
            advanceToNextInputMode()
        }
    }

    func keyboard(_ keyboard: KeyboardView, didLongPress spec: KeySpec) {
        guard !skipLongPress, let replacement = spec.longPress else { return }
        proxy.deleteBackward()           // убираем букву, вставленную при касании
        proxy.insertText(replacement)
    }

    func keyboardDidSwipeSpace(_ keyboard: KeyboardView) {
        language = (language == .en) ? .ru : .en
        Settings.language = (language == .ru) ? "ru" : "en"
        kb.setLanguageLabel(language == .ru ? "RU" : "EN")
        if layoutID != .sym {
            layoutID = language
            kb.showLayout(language)
        }
    }

    // MARK: typing

    private func typeChar(_ s: String, _ spec: KeySpec) {
        if ctrl != .off {
            let key = (spec.shortcut ?? s).lowercased()
            let handled = ctrlShortcut(key)
            releaseCtrlIfOnce()
            if handled {
                skipLongPress = true
                return
            }
        }
        proxy.insertText(shift == .off ? s : s.uppercased())
        if shift == .once { setShift(.off) }
    }

    // MARK: modifiers

    private func nextState(_ s: ModState, last: inout Date) -> ModState {
        let now = Date()
        defer { last = now }
        switch s {
        case .off: return .once
        case .once: return now.timeIntervalSince(last) < 0.35 ? .locked : .off
        case .locked: return .off
        }
    }

    private func setShift(_ s: ModState) {
        shift = s
        kb.updateShift(s)
    }

    private func setCtrl(_ s: ModState) {
        ctrl = s
        kb.updateCtrl(s)
    }

    private func releaseCtrlIfOnce() {
        if ctrl == .once { setCtrl(.off) }
    }

    // MARK: ctrl shortcuts (эмуляция)

    private func ctrlShortcut(_ key: String) -> Bool {
        switch key {
        case "c":
            if let t = proxy.selectedText { UIPasteboard.general.string = t }
        case "x":
            if let t = proxy.selectedText {
                UIPasteboard.general.string = t
                proxy.deleteBackward()
            }
        case "v":
            if let t = UIPasteboard.general.string { proxy.insertText(t) }
        case "a":                                   // как в терминале: в начало строки
            proxy.adjustTextPosition(byCharacterOffset: -lineColumn())
        case "e":                                   // в конец строки
            proxy.adjustTextPosition(byCharacterOffset: lineRest())
        case "w":
            deleteWord()
        case "u":                                   // удалить до начала строки
            for _ in 0..<min(lineColumn(), 500) { proxy.deleteBackward() }
        case "k":                                   // удалить до конца строки
            let n = min(lineRest(), 500)
            proxy.adjustTextPosition(byCharacterOffset: n)
            for _ in 0..<n { proxy.deleteBackward() }
        default:
            return false
        }
        return true
    }

    // MARK: cursor helpers

    private var before: String { proxy.documentContextBeforeInput ?? "" }
    private var after: String { proxy.documentContextAfterInput ?? "" }

    private func lineColumn() -> Int {
        (before.components(separatedBy: "\n").last ?? "").count
    }

    private func lineRest() -> Int {
        (after.components(separatedBy: "\n").first ?? "").count
    }

    private func wordLengthBefore() -> Int {
        let chars = Array(before)
        var i = chars.count
        while i > 0, chars[i - 1].isWhitespace { i -= 1 }
        while i > 0, !chars[i - 1].isWhitespace { i -= 1 }
        return chars.count - i
    }

    private func wordLengthAfter() -> Int {
        let chars = Array(after)
        var i = 0
        while i < chars.count, chars[i].isWhitespace { i += 1 }
        while i < chars.count, !chars[i].isWhitespace { i += 1 }
        return i
    }

    private func deleteWord() {
        if proxy.selectedText != nil {
            proxy.deleteBackward()
            return
        }
        for _ in 0..<min(wordLengthBefore(), 200) { proxy.deleteBackward() }
    }

    private func moveCursor(_ a: Arrow) {
        let word = ctrl != .off
        switch a {
        case .left:
            proxy.adjustTextPosition(byCharacterOffset: word ? -wordLengthBefore() : -1)
        case .right:
            proxy.adjustTextPosition(byCharacterOffset: word ? wordLengthAfter() : 1)
        case .up:
            moveVertical(up: true)
        case .down:
            moveVertical(up: false)
        }
    }

    /// Вверх/вниз по «жёстким» строкам (разделённым \n). Мягкий перенос не учитывается.
    private func moveVertical(up: Bool) {
        let beforeLines = before.components(separatedBy: "\n")
        let col = beforeLines.last?.count ?? 0

        if up {
            if beforeLines.count >= 2 {
                let prevLen = beforeLines[beforeLines.count - 2].count
                let target = min(col, prevLen)
                proxy.adjustTextPosition(byCharacterOffset: -(col + 1 + (prevLen - target)))
            } else {
                proxy.adjustTextPosition(byCharacterOffset: -col)
            }
        } else {
            let afterLines = after.components(separatedBy: "\n")
            let rest = afterLines.first?.count ?? 0
            if afterLines.count >= 2 {
                proxy.adjustTextPosition(byCharacterOffset: rest + 1 + min(col, afterLines[1].count))
            } else {
                proxy.adjustTextPosition(byCharacterOffset: rest)
            }
        }
    }
}
