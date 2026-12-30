import UIKit

extension RGB {
    var color: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }
}

// The height request describes the controls. UIKit's actual bounds still determine their frames.
enum KeyboardLayoutEngine {
    static let rowCount = 4
    static let rowSpacing: CGFloat = 6
    static let sideInset: CGFloat = 5
    static let topInset: CGFloat = 6
    static let bottomInset: CGFloat = 6
    static let selectorSpacing: CGFloat = 7
    static let selectorHeight: CGFloat = 40

    static func preferredHeight(
        width: CGFloat, safeArea: UIEdgeInsets, idiom: UIUserInterfaceIdiom,
        orientation: UIInterfaceOrientation, verticalSizeClass: UIUserInterfaceSizeClass
    ) -> CGFloat {
        let available = max(0, width - safeArea.left - safeArea.right - 2 * sideInset)
        let compact = verticalSizeClass == .compact || orientation.isLandscape
        let rowHeight: CGFloat
        if available == 0 {
            // Initial presentation can precede the first usable width.
            rowHeight = 43
        } else if idiom == .pad && available >= 500 {
            rowHeight = min(56, max(46, available / 14))
        } else if compact && idiom != .pad {
            rowHeight = min(36, max(32, available / 18))
        } else {
            // A floating iPad keyboard uses the same key proportions as a narrow phone.
            rowHeight = min(47, max(38, available / 9))
        }
        let controls =
            topInset + selectorHeight + selectorSpacing + bottomInset
            + CGFloat(rowCount) * rowHeight + CGFloat(rowCount - 1) * rowSpacing
        return ceil(controls + safeArea.top + safeArea.bottom)
    }
}

@MainActor
final class KeyboardSurface {
    let panel = KeyboardPanel()
    private let backdrop = KeyboardBackgroundView()
    private weak var root: UIView?
    private var roundedTopCorners = false

    func isInstalled(in root: UIView) -> Bool {
        self.root === root && backdrop.superview === root && panel.superview === root
    }

    func install(in root: UIView, roundedTopCorners: Bool = false) {
        self.roundedTopCorners = roundedTopCorners
        guard !isInstalled(in: root) else { return }
        // Reuse the controls and the decoded photo if UIKit supplies a different input view.
        backdrop.removeFromSuperview()
        panel.removeFromSuperview()
        self.root = root
        backdrop.setRoundedTopCorners(roundedTopCorners)
        applyRootAppearance()
        // Both siblings cover the input view; only the controls use safe-area anchors.
        for child in [backdrop, panel] as [UIView] {
            root.addSubview(child)
            child.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                child.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                child.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                child.topAnchor.constraint(equalTo: root.topAnchor),
                child.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            ])
        }
    }

    func configure(_ preferences: KeyboardPreferences) {
        backdrop.configure(preferences.theme)
        applyRootAppearance()
        panel.configure(preferences)
    }

    func applyRootAppearance() {
        guard let root else { return }
        if roundedTopCorners {
            if #available(iOS 26, *) {
                // iOS 26+ wraps custom keyboards in a rounded Liquid Glass container whose outer
                // top chrome sits above the extension's window. Keep the root clear and match the
                // top corner curve on the theme backdrop so the edge transitions cleanly.
                if root.isOpaque { root.isOpaque = false }
                if root.backgroundColor != .clear { root.backgroundColor = .clear }
                return
            }
        }
        if !root.isOpaque { root.isOpaque = true }
        if root.backgroundColor != backdrop.backgroundColor {
            root.backgroundColor = backdrop.backgroundColor
        }
    }

    #if DEBUG
        var backgroundFrame: CGRect { backdrop.frame }
        var photoFrame: CGRect { backdrop.photoFrame }
    #endif
}

private final class KeyboardBackgroundView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    private let photo = UIImageView()
    private var loadingPhoto: Task<Void, Never>?
    private var background = KeyboardTheme.bundled[0].background
    private var gradientEnd: RGB?
    private var imageData: Data?

    init() {
        super.init(frame: .zero)
        isOpaque = true
        isUserInteractionEnabled = false
        backgroundColor = background.color
        photo.contentMode = .scaleAspectFill
        photo.clipsToBounds = true
        addSubview(photo)
    }

    func setRoundedTopCorners(_ enabled: Bool) {
        guard #available(iOS 26, *), enabled else {
            isOpaque = true
            clipsToBounds = false
            layer.cornerRadius = 0
            return
        }
        isOpaque = false
        clipsToBounds = true
        layer.cornerCurve = .continuous
        layer.cornerRadius = 20
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
    }

    required init?(coder: NSCoder) { fatalError("Programmatic background") }

    override func layoutSubviews() {
        super.layoutSubviews()
        if photo.frame != bounds { photo.frame = bounds }
    }

    #if DEBUG
        var photoFrame: CGRect { photo.frame }
    #endif

    func configure(_ theme: KeyboardTheme) {
        if background != theme.background || gradientEnd != theme.gradientEnd {
            background = theme.background
            gradientEnd = theme.gradientEnd
            backgroundColor = background.color
            if let gradient = layer as? CAGradientLayer {
                gradient.startPoint = .zero
                gradient.endPoint = CGPoint(x: 1, y: 1)
                gradient.colors = gradientEnd.map { [background.color.cgColor, $0.color.cgColor] }
            }
        }
        if imageData != theme.image {
            imageData = theme.image
            loadPhoto(imageData)
        }
    }

    private func loadPhoto(_ data: Data?) {
        loadingPhoto?.cancel()
        loadingPhoto = nil
        photo.image = nil
        guard let data else { return }
        loadingPhoto = Task.detached(priority: .userInitiated) { [weak self] in
            guard !Task.isCancelled, let image = UIImage(data: data)?.preparingForDisplay() else { return }
            await MainActor.run {
                if !Task.isCancelled { self?.photo.image = image }
            }
        }
    }

    deinit { loadingPhoto?.cancel() }
}

@MainActor
final class KeyboardPanel: UIView {
    private enum Layout { case letters, numbers, symbols, special }
    var insert: (String) -> Void = { _ in }
    var delete: () -> Void = {}
    weak var inputController: UIInputViewController? {
        didSet { if oldValue !== inputController { updateGlobe() } }
    }
    var selectStyle: (TextStyle) -> Void = { _ in }
    private var theme = KeyboardTheme.bundled[0]
    private var style = TextStyle.plain
    private var layout = Layout.letters
    private var shifted = false
    private var locked = false
    private var lastShift = Date.distantPast
    private var repeatingDelete: Task<Void, Never>?
    private let rows = UIStackView()
    private let selector = FontStyleSelectorView()

    init() {
        super.init(frame: .zero)
        isOpaque = false
        backgroundColor = .clear
        rows.axis = .vertical
        rows.spacing = KeyboardLayoutEngine.rowSpacing
        rows.distribution = .fillEqually
        for item in [rows, selector] {
            addSubview(item)
            item.translatesAutoresizingMaskIntoConstraints = false
        }
        selector.onSelection = { [weak self] style in
            guard let self else { return }
            changeStyle(style)
            selectStyle(style)
        }
        selector.configure(background: theme.background, highlight: theme.special)
        let safeArea = safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            selector.leadingAnchor.constraint(
                equalTo: safeArea.leadingAnchor, constant: KeyboardLayoutEngine.sideInset),
            selector.trailingAnchor.constraint(
                equalTo: safeArea.trailingAnchor, constant: -KeyboardLayoutEngine.sideInset),
            selector.topAnchor.constraint(
                equalTo: safeArea.topAnchor, constant: KeyboardLayoutEngine.topInset),
            rows.leadingAnchor.constraint(equalTo: selector.leadingAnchor),
            rows.trailingAnchor.constraint(equalTo: selector.trailingAnchor),
            rows.topAnchor.constraint(
                equalTo: selector.bottomAnchor, constant: KeyboardLayoutEngine.selectorSpacing),
            rows.bottomAnchor.constraint(
                equalTo: safeArea.bottomAnchor, constant: -KeyboardLayoutEngine.bottomInset),
        ])
        prepareKeys()
    }

    required init?(coder: NSCoder) { fatalError("Programmatic keyboard") }

    func configure(_ preferences: KeyboardPreferences) {
        let next = preferences.theme
        if theme.face != next.face {
            fonts.removeAll(keepingCapacity: true)
        }
        let changed =
            theme.key != next.key || theme.text != next.text || theme.special != next.special
            || theme.specialText != next.specialText || theme.face != next.face
            || theme.radius != next.radius || theme.border != next.border
        if theme.darkAppearance != next.darkAppearance {
            overrideUserInterfaceStyle = next.darkAppearance ? .dark : .light
        }
        let opacityChanged = theme.keyOpacity != next.keyOpacity
        let shadowChanged = (theme.keyOpacity < 1) != (next.keyOpacity < 1)
        theme = next
        if changed {
            applyAppearance()
        } else if opacityChanged {
            updateKeyBackgrounds(updateShadows: shadowChanged)
        }
        selector.configure(background: next.background, highlight: next.special)
        if style != preferences.style { changeStyle(preferences.style) }
    }

    private static let lines: [Layout: [String]] = [
        .letters: ["qwertyuiop", "asdfghjkl", "zxcvbnm"],
        .numbers: ["1234567890", "-/:;()$&@“", ".,?!'"],
        .symbols: ["[]{}#%^*+=", "_\\|~<>€£¥•", ".,?!'"],
        .special: ["♡♥✦★☆☾☀✿❀♪", "∞✓→↗◆△✧☁☺✈", "♧♢♤⚡︎☘︎♬✩"],
    ]
    private var keyRows: [[UIButton]] = []
    private let secondRow = UIStackView()
    private var letterTitles: [(lower: String, upper: String)] = []
    private let shiftKey = UIButton(type: .system)
    private let modeKey = UIButton(type: .system)
    private let globe = UIButton(type: .system)
    private var globeWidth: NSLayoutConstraint?
    private var controls: [UIButton] = []
    private var fonts: [CGFloat: UIFont] = [:]

    private func prepareKeys() {
        TextStyle.prepareMappings()
        for (index, count) in [10, 10, 7].enumerated() {
            let row = index == 1 ? secondRow : UIStackView()
            row.spacing = 4
            row.distribution = .fillEqually
            if index == 2 {
                addControl(shiftKey, to: row) { $0.shift() }
            }
            let keys = (0..<count).map { _ in
                let key = makeKey("")
                key.addAction(
                    UIAction { [weak self, weak key] _ in
                        guard let self, let title = key?.currentTitle else { return }
                        insert(title)
                        if shifted && !locked && layout == .letters {
                            shifted = false
                            updateCase()
                        }
                    }, for: .touchUpInside)
                row.addArrangedSubview(key)
                return key
            }
            keyRows.append(keys)
            if index == 2 {
                let key = makeKey("⌫")
                key.accessibilityLabel = "Delete"
                key.addAction(UIAction { [weak self] _ in self?.startDelete() }, for: .touchDown)
                key.addAction(
                    UIAction { [weak self] _ in self?.stopDelete() },
                    for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
                controls.append(key)
                row.addArrangedSubview(key)
            }
            rows.addArrangedSubview(row)
        }

        let bottom = UIStackView()
        bottom.spacing = 4
        addControl(modeKey, to: bottom) { $0.changeLayout($0.layout == .letters ? .numbers : .letters) }
        globe.setTitle("🌐", for: .normal)
        globe.accessibilityLabel = "Switch keyboard"
        controls.append(globe)
        bottom.addArrangedSubview(globe)
        addControl(makeKey("♡"), to: bottom) { $0.changeLayout(.special) }
        addControl(makeKey("space"), to: bottom) { $0.insert(" ") }
        addControl(makeKey("return"), to: bottom) { $0.insert("\n") }
        for (index, key) in bottom.arrangedSubviews.enumerated() {
            if index == 3 { continue }
            let width = key.widthAnchor.constraint(
                equalTo: bottom.widthAnchor, multiplier: index == 4 ? 0.2 : 0.13)
            if key == globe { globeWidth = width } else { width.isActive = true }
        }
        rows.addArrangedSubview(bottom)
        updateGlobe()
        prepareLetters()
        updateLayout()
        overrideUserInterfaceStyle = theme.darkAppearance ? .dark : .light
        applyAppearance()
    }

    private func makeKey(_ label: String) -> UIButton {
        let key = UIButton(type: .system)
        key.setTitle(label, for: .normal)
        key.titleLabel?.adjustsFontSizeToFitWidth = true
        key.titleLabel?.minimumScaleFactor = 0.55
        key.titleLabel?.lineBreakMode = .byClipping
        key.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return key
    }

    private func addControl(_ key: UIButton, to row: UIStackView, action: @escaping (KeyboardPanel) -> Void) {
        controls.append(key)
        key.addAction(
            UIAction { [weak self] _ in
                if let self { action(self) }
            }, for: .touchUpInside)
        row.addArrangedSubview(key)
    }

    private func updateGlobe() {
        globe.removeTarget(nil, action: nil, for: .allTouchEvents)
        let visible = inputController != nil
        if !visible { globeWidth?.isActive = false }
        globe.isHidden = !visible
        if let inputController {
            globeWidth?.isActive = true
            globe.addTarget(
                inputController, action: #selector(UIInputViewController.handleInputModeList(from:with:)),
                for: .allTouchEvents)
        }
    }

    private func prepareLetters() {
        letterTitles = Self.lines[.letters, default: []].joined().map { letter in
            (style.transform(String(letter)), style.transform(letter.uppercased()))
        }
    }

    private func changeStyle(_ item: TextStyle) {
        style = item
        selector.select(item)
        prepareLetters()
        if layout == .letters { updateCase() } else if layout != .special { updateLayout() }
    }

    private func updateCase() {
        shiftKey.setTitle(locked ? "⇪" : shifted ? "⬆︎" : "⇧", for: .normal)
        var index = 0
        for row in keyRows {
            for key in row where !key.isHidden {
                let titles = letterTitles[index]
                key.setTitle(shifted ? titles.upper : titles.lower, for: .normal)
                index += 1
            }
        }
    }

    private func shift() {
        guard layout == .letters else {
            changeLayout(layout == .numbers ? .symbols : .numbers)
            return
        }
        let now = Date()
        let previous = shifted
        locked = shifted && !locked && now.timeIntervalSince(lastShift) < 0.35
        shifted = locked || !shifted
        lastShift = now
        if previous == shifted { shiftKey.setTitle("⇪", for: .normal) } else { updateCase() }
    }

    private func changeLayout(_ target: Layout) {
        guard target != layout else { return }
        stopDelete()
        layout = target
        shifted = locked
        updateLayout()
    }

    func applyInputType(_ type: UIKeyboardType) {
        switch type {
        case .numberPad, .decimalPad, .asciiCapableNumberPad, .numbersAndPunctuation:
            changeLayout(.numbers)
        default:
            changeLayout(.letters)
        }
    }

    private func updateLayout() {
        let letters = layout == .letters
        secondRow.isLayoutMarginsRelativeArrangement = letters
        secondRow.layoutMargins = letters ? UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16) : .zero
        modeKey.setTitle(letters ? "123" : "ABC", for: .normal)
        for (row, line) in zip(keyRows, Self.lines[layout, default: []]) {
            var characters = line.makeIterator()
            for key in row {
                guard let character = characters.next() else {
                    key.isHidden = true
                    continue
                }
                key.isHidden = false
                if !letters {
                    let value = String(character)
                    key.setTitle(layout == .special ? value : style.transform(value), for: .normal)
                }
            }
        }
        if letters {
            updateCase()
        } else {
            shiftKey.setTitle(layout == .numbers ? "#+=" : "123", for: .normal)
        }
    }

    private func applyAppearance() {
        updateKeyBackgrounds(updateShadows: true)
        for row in keyRows {
            for key in row { paint(key, special: false, size: 21) }
        }
        for key in controls { paint(key, special: true, size: 15) }
    }

    private func updateKeyBackgrounds(updateShadows: Bool) {
        let normal = theme.key.color.withAlphaComponent(theme.keyOpacity)
        let special = theme.special.color.withAlphaComponent(theme.keyOpacity)
        let shadow: Float = theme.keyOpacity < 1 ? 1 : 0
        func update(_ key: UIButton, color: UIColor) {
            key.backgroundColor = color
            if updateShadows { key.titleLabel?.layer.shadowOpacity = shadow }
        }
        for row in keyRows {
            for key in row { update(key, color: normal) }
        }
        for key in controls { update(key, color: special) }
    }

    private func paint(_ key: UIButton, special: Bool, size: CGFloat) {
        let foreground = special ? theme.specialText : theme.text
        let text = foreground.color
        key.setTitleColor(text, for: .normal)
        // Keep a contrasting edge around the glyph on transparent keys, even over a photo.
        let brightness = 0.299 * foreground.red + 0.587 * foreground.green + 0.114 * foreground.blue
        key.titleLabel?.layer.shadowColor = (brightness > 0.5 ? UIColor.black : UIColor.white).cgColor
        key.titleLabel?.layer.shadowOffset = .zero
        key.titleLabel?.layer.shadowRadius = 1.5
        key.layer.cornerRadius = theme.radius
        key.layer.borderWidth = theme.border
        key.layer.borderColor = text.withAlphaComponent(0.35).cgColor
        key.titleLabel?.font = font(size: size)
    }

    private func font(size: CGFloat) -> UIFont {
        if let cached = fonts[size] { return cached }
        let font = UIFont.systemFont(ofSize: size, weight: .medium)
        let design: UIFontDescriptor.SystemDesign
        switch theme.face {
        case .system: design = .default
        case .mono: design = .monospaced
        case .rounded: design = .rounded
        case .serif: design = .serif
        }
        let resolved = UIFont(
            descriptor: font.fontDescriptor.withDesign(design) ?? font.fontDescriptor, size: size)
        fonts[size] = resolved
        return resolved
    }

    private func startDelete() {
        stopDelete()
        delete()
        repeatingDelete = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            while !Task.isCancelled, self != nil {
                self?.delete()
                do { try await Task.sleep(for: .milliseconds(75)) } catch { return }
            }
        }
    }

    func stopDelete() {
        repeatingDelete?.cancel()
        repeatingDelete = nil
    }

    deinit {
        repeatingDelete?.cancel()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopDelete() }
    }
}
