import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboard(_ keyboard: KeyboardView, didPress spec: KeySpec)
    func keyboard(_ keyboard: KeyboardView, didLongPress spec: KeySpec)
    func keyboardDidSwipeSpace(_ keyboard: KeyboardView)
}

// MARK: - KeyboardView

/// Вся клавиатура. Все три раскладки создаются один раз при старте,
/// переключение = hidden true/false без анимации и без пересоздания.
final class KeyboardView: UIView {

    weak var delegate: KeyboardViewDelegate?
    var longPressDelay: TimeInterval = 0.28

    private(set) var theme: Theme
    private(set) var current: LayoutID = .en
    private var layouts: [LayoutID: LayoutView] = [:]

    private var allKeys: [KeyView] { layouts.values.flatMap { $0.keys } }

    init(theme: Theme) {
        self.theme = theme
        super.init(frame: .zero)
        isOpaque = true
        isMultipleTouchEnabled = true
        backgroundColor = theme.background

        for id in LayoutID.allCases {
            let rows = Layouts.rows(id).map { row in
                row.map { KeyView(spec: $0, theme: theme, owner: self) }
            }
            let lv = LayoutView(rows: rows)
            lv.backgroundColor = theme.background
            lv.isHidden = (id != .en)
            addSubview(lv)
            layouts[id] = lv
        }
        setGlobeVisible(false)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layouts.values.forEach { $0.frame = bounds }
    }

    // MARK: API

    func showLayout(_ id: LayoutID) {
        UIView.performWithoutAnimation {
            layouts[current]?.isHidden = true
            layouts[id]?.isHidden = false
            layouts[id]?.setNeedsLayout()
            current = id
        }
    }

    func apply(theme: Theme) {
        self.theme = theme
        backgroundColor = theme.background
        layouts.values.forEach { $0.backgroundColor = theme.background }
        allKeys.forEach { $0.apply(theme: theme) }
    }

    func updateShift(_ state: ModState) { allKeys.forEach { $0.applyShift(state) } }
    func updateCtrl(_ state: ModState) { allKeys.forEach { $0.applyCtrl(state) } }

    func setLanguageLabel(_ text: String) {
        for k in allKeys where k.spec.kind == .space { k.setLabel(text) }
    }

    func setGlobeVisible(_ visible: Bool) {
        for k in allKeys where k.spec.kind == .globe { k.isHidden = !visible }
        layouts.values.forEach { $0.setNeedsLayout() }
    }

    // MARK: events from keys

    func emitPress(_ spec: KeySpec) { delegate?.keyboard(self, didPress: spec) }
    func emitLongPress(_ spec: KeySpec) { delegate?.keyboard(self, didLongPress: spec) }
    func emitSwipe() { delegate?.keyboardDidSwipeSpace(self) }
}

// MARK: - LayoutView

/// Один набор из 7 рядов. Ручная раскладка кадров (без Auto Layout) — быстро и без скруглений.
final class LayoutView: UIView {
    let rows: [[KeyView]]
    var keys: [KeyView] { rows.flatMap { $0 } }

    private let gap: CGFloat = 1

    init(rows: [[KeyView]]) {
        self.rows = rows
        super.init(frame: .zero)
        rows.flatMap { $0 }.forEach { self.addSubview($0) }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !rows.isEmpty, bounds.width > 0 else { return }

        let scale = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }

        let n = CGFloat(rows.count)
        let rowH = (bounds.height - gap * (n + 1)) / n

        for (r, row) in rows.enumerated() {
            let visible = row.filter { !$0.isHidden }
            let total = visible.reduce(0) { $0 + $1.spec.weight }
            let avail = bounds.width - gap * CGFloat(visible.count + 1)
            let y = snap(gap + CGFloat(r) * (rowH + gap))
            let h = snap(gap + CGFloat(r) * (rowH + gap) + rowH) - y
            var x = gap
            for k in visible {
                let w = avail * k.spec.weight / total
                let fx = snap(x)
                let fw = snap(x + w) - fx
                k.frame = CGRect(x: fx, y: y, width: fw, height: h)
                x += w + gap
            }
        }
    }
}

// MARK: - KeyView

/// Клавиша. Касания обрабатываются напрямую (без UIControl/жестов) -> минимальная задержка.
/// Обычные клавиши срабатывают в touchDown. Пробел — при отпускании (чтобы отличить от свайпа).
final class KeyView: UIView {

    let spec: KeySpec
    private weak var owner: KeyboardView?
    private var theme: Theme

    private let label = UILabel()
    private let icon = UIImageView()

    private var isPressed = false
    private var isActive = false
    private var swiped = false
    private var startX: CGFloat = 0

    private var longTimer: Timer?
    private var repeatTimer: Timer?

    init(spec: KeySpec, theme: Theme, owner: KeyboardView) {
        self.spec = spec
        self.theme = theme
        self.owner = owner
        super.init(frame: .zero)

        isOpaque = true
        isMultipleTouchEnabled = false
        layer.cornerRadius = 0

        label.text = spec.label
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.isUserInteractionEnabled = false
        addSubview(label)

        icon.contentMode = .scaleAspectFit
        icon.isUserInteractionEnabled = false
        addSubview(icon)

        if let name = spec.symbol {
            setSymbol(name)
            label.isHidden = true
        } else {
            icon.isHidden = true
        }
        refreshColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit { cancelTimers() }

    // MARK: layout / appearance

    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height
        let base = min(22, h * 0.46)
        label.font = .systemFont(ofSize: spec.label.count > 1 ? base * 0.7 : base)
        label.frame = bounds
        icon.frame = bounds.insetBy(dx: 4, dy: h * 0.25)
    }

    func apply(theme: Theme) {
        self.theme = theme
        refreshColors()
    }

    private func setSymbol(_ name: String) {
        let cfg = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        icon.image = UIImage(systemName: name, withConfiguration: cfg)
    }

    private func refreshColors() {
        let bg: UIColor
        if isActive {
            bg = theme.active
        } else if spec.isSpecial {
            bg = isPressed ? theme.specialPressed : theme.special
        } else {
            bg = isPressed ? theme.pressed : theme.key
        }
        backgroundColor = bg
        let fg = isActive ? theme.activeText : theme.text
        label.textColor = fg
        icon.tintColor = fg
    }

    private func setPressed(_ p: Bool) {
        isPressed = p
        refreshColors()
    }

    func setLabel(_ text: String) { label.text = text }

    func applyShift(_ state: ModState) {
        switch spec.kind {
        case .shift:
            isActive = state != .off
            switch state {
            case .off: setSymbol("shift")
            case .once: setSymbol("shift.fill")
            case .locked: setSymbol("capslock.fill")
            }
            refreshColors()
        case .char(let c):
            label.text = state == .off ? c : c.uppercased()
        default:
            break
        }
    }

    func applyCtrl(_ state: ModState) {
        guard spec.kind == .ctrl else { return }
        isActive = state != .off
        label.text = state == .locked ? "CTRL" : "ctrl"
        refreshColors()
    }

    // MARK: touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, let owner = owner else { return }
        startX = t.location(in: self).x
        swiped = false
        setPressed(true)

        if spec.kind == .space { return }   // пробел — на отпускании

        owner.emitPress(spec)

        if spec.isRepeatable {
            repeatTimer = schedule(after: 0.4, repeats: false) { [weak self] in
                guard let self = self else { return }
                self.repeatTimer = self.schedule(after: 0.05, repeats: true) { [weak self] in
                    guard let self = self else { return }
                    self.owner?.emitPress(self.spec)
                }
            }
        }

        if spec.longPress != nil {
            longTimer = schedule(after: owner.longPressDelay, repeats: false) { [weak self] in
                guard let self = self else { return }
                self.owner?.emitLongPress(self.spec)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard spec.kind == .space, !swiped, let t = touches.first else { return }
        if abs(t.location(in: self).x - startX) > 30 {
            swiped = true
            owner?.emitSwipe()
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        cancelTimers()
        setPressed(false)
        if spec.kind == .space && !swiped {
            owner?.emitPress(spec)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        cancelTimers()
        setPressed(false)
    }

    // MARK: timers

    private func schedule(after: TimeInterval, repeats: Bool, _ block: @escaping () -> Void) -> Timer {
        let t = Timer(timeInterval: after, repeats: repeats) { _ in block() }
        RunLoop.main.add(t, forMode: .common)
        return t
    }

    private func cancelTimers() {
        longTimer?.invalidate(); longTimer = nil
        repeatTimer?.invalidate(); repeatTimer = nil
    }
}
