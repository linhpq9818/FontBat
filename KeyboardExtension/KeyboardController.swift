import UIKit

#if DEBUG
    import OSLog
#endif

// Capture only public host traits. Do not retain the host, proxy, or document contents.
private struct KeyboardContext: Equatable {
    let root: ObjectIdentifier
    let bounds: CGRect
    let safeArea: UIEdgeInsets
    let idiom: UIUserInterfaceIdiom
    let orientation: UIInterfaceOrientation
    let verticalSizeClass: UIUserInterfaceSizeClass
    let interfaceStyle: UIUserInterfaceStyle
    let inputType: UIKeyboardType
    let inputAppearance: UIKeyboardAppearance
    let needsGlobe: Bool

    var preferredHeight: CGFloat {
        KeyboardLayoutEngine.preferredHeight(
            width: bounds.width, safeArea: safeArea, idiom: idiom,
            orientation: orientation, verticalSizeClass: verticalSizeClass)
    }
}

final class KeyboardController: UIInputViewController {
    private let surface = KeyboardSurface()
    private var panel: KeyboardPanel { surface.panel }
    private let reader = PreferencesReader()
    private var preferences: KeyboardPreferences?
    private var localStyle: TextStyle?
    private var loading: Task<Void, Never>?
    private var context: KeyboardContext?
    private var heightConstraint: NSLayoutConstraint?
    private var presenting = false

    #if DEBUG
        private static let log = Logger(
            subsystem: "com.linhpq.FontBat.Keyboard", category: "KeyboardGeometry")
        private let controllerID = UUID().uuidString
        private var presentation = 0
        private var rootRevision = 0
        private var lastLoggedFrames: (CGRect, CGRect, CGRect)?
    #endif

    override func viewDidLoad() {
        super.viewDidLoad()
        panel.insert = { [weak self] in self?.textDocumentProxy.insertText($0) }
        panel.delete = { [weak self] in self?.textDocumentProxy.deleteBackward() }
        panel.selectStyle = { [weak self] in self?.localStyle = $0 }
        registerForTraitChanges([
            UITraitUserInterfaceStyle.self, UITraitUserInterfaceIdiom.self,
            UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self,
        ]) { (controller: KeyboardController, _) in
            controller.refreshContext("traits")
        }
        refreshContext("loaded")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenting = true
        #if DEBUG
            presentation += 1
        #endif
        refreshContext("willAppear", presentingNow: true)
        loading?.cancel()
        loading = Task { [weak self, reader] in
            guard let latest = await reader.load(), let self, !Task.isCancelled else { return }
            if let preferences, preferences.style != latest.style { localStyle = nil }
            guard preferences != latest else { return }
            preferences = latest
            var current = latest
            current.style = localStyle ?? latest.style
            surface.configure(current)
            #if DEBUG
                logGeometry("preferences")
            #endif
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        refreshContext("didAppear", presentingNow: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshContext("layout")
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        refreshContext("safeArea")
    }

    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        refreshInputTraits()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        refreshInputTraits()
    }

    private func refreshInputTraits() {
        guard presenting, let context else { return }
        let proxy = textDocumentProxy
        if context.inputType != (proxy.keyboardType ?? .default)
            || context.inputAppearance != (proxy.keyboardAppearance ?? .default)
        {
            refreshContext("inputTraits")
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        presenting = false
        loading?.cancel()
        panel.stopDelete()
    }

    private func refreshContext(_ event: String, presentingNow: Bool = false) {
        guard isViewLoaded else { return }
        let root: UIView = inputView ?? view
        let traits = root.traitCollection
        let proxy = presenting ? textDocumentProxy : nil
        let next = KeyboardContext(
            root: ObjectIdentifier(root), bounds: root.bounds, safeArea: root.safeAreaInsets,
            idiom: traits.userInterfaceIdiom,
            orientation: root.window?.windowScene?.effectiveGeometry.interfaceOrientation ?? .unknown,
            verticalSizeClass: traits.verticalSizeClass, interfaceStyle: traits.userInterfaceStyle,
            inputType: proxy?.keyboardType ?? .default,
            inputAppearance: proxy?.keyboardAppearance ?? .default,
            needsGlobe: presenting && needsInputModeSwitchKey)
        let previous = context
        let newRoot = heightConstraint?.firstItem !== root
        let detached = !surface.isInstalled(in: root)
        let changed = previous != next || newRoot || detached || heightConstraint?.isActive != true
        if changed || presentingNow {
            context = next
            if detached { surface.install(in: root, roundedTopCorners: true) }
            let desired = next.preferredHeight
            if newRoot {
                #if DEBUG
                    rootRevision += 1
                #endif
                heightConstraint?.isActive = false
                let constraint = root.heightAnchor.constraint(equalToConstant: desired)
                constraint.priority = .defaultHigh
                heightConstraint = constraint
            }
            if let heightConstraint {
                if heightConstraint.constant != desired { heightConstraint.constant = desired }
                if !heightConstraint.isActive { heightConstraint.isActive = true }
            }
            if next.needsGlobe != previous?.needsGlobe {
                panel.inputController = next.needsGlobe ? self : nil
            }
            if previous?.inputType != next.inputType { panel.applyInputType(next.inputType) }
            surface.applyRootAppearance()
        }
        #if DEBUG
            let frames = (panel.frame, surface.backgroundFrame, surface.photoFrame)
            if changed || presentingNow || lastLoggedFrames.map({ $0 != frames }) != false {
                logGeometry(event)
            }
        #endif
    }

    #if DEBUG
        private func logGeometry(_ event: String) {
            guard let context else { return }
            lastLoggedFrames = (panel.frame, surface.backgroundFrame, surface.photoFrame)
            let themeID = preferences?.theme.id ?? KeyboardTheme.bundled[0].id
            let bounds = NSCoder.string(for: context.bounds)
            let panelFrame = NSCoder.string(for: panel.frame)
            let backgroundFrame = NSCoder.string(for: surface.backgroundFrame)
            let photoFrame = NSCoder.string(for: surface.photoFrame)
            let insets = NSCoder.string(for: context.safeArea)
            let style = context.interfaceStyle
            let appearance = style == .dark ? "dark" : style == .light ? "light" : "unspecified"
            let height = heightConstraint?.constant ?? 0
            let active = heightConstraint?.isActive == true
            Self.log.notice(
                "event=\(event, privacy: .public) controller=\(self.controllerID, privacy: .public) presentation=\(self.presentation) rootRevision=\(self.rootRevision) root=\(bounds, privacy: .public) panel=\(panelFrame, privacy: .public) background=\(backgroundFrame, privacy: .public) photo=\(photoFrame, privacy: .public) safeArea=\(insets, privacy: .public) height=\(height) active=\(active) interfaceStyle=\(appearance, privacy: .public) orientation=\(context.orientation.rawValue) keyboardType=\(context.inputType.rawValue) keyboardAppearance=\(context.inputAppearance.rawValue) themeID=\(themeID, privacy: .public)"
            )
        }
    #endif
}

private actor PreferencesReader {
    private let storage = SharedStorage()
    private var version: SharedStorage.Version?
    private var cached: KeyboardPreferences?

    func load() -> KeyboardPreferences? {
        let current = storage.version(SharedStorage.keyboardFile)
        if let current, current == version, let cached { return cached }
        let latest: KeyboardPreferences? = storage.read(SharedStorage.keyboardFile)
        cached = latest
        version = current
        return latest
    }
}
