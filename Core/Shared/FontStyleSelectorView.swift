import UIKit

@MainActor
final class FontStyleSelectorView: UIView {
    var onSelection: ((TextStyle) -> Void)?

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private var controls: [TextStyle: StyleControl] = [:]
    private var selected = TextStyle.plain
    private var needsReveal = true
    private var lastWidth: CGFloat = 0
    private var palette: Palette?

    private struct Palette: Equatable {
        let background: RGB
        let highlight: RGB
    }

    init() {
        super.init(frame: .zero)
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        if #available(iOS 26, *) {
            layer.cornerCurve = .continuous
            layer.cornerRadius = 12
            clipsToBounds = true
            scrollView.topEdgeEffect.isHidden = true
            scrollView.bottomEdgeEffect.isHidden = true
            scrollView.leftEdgeEffect.isHidden = true
            scrollView.rightEdgeEffect.isHidden = true
        }
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)

        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        let content = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: KeyboardLayoutEngine.selectorHeight),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -4),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 2),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -2),
            stack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor, constant: -4),
        ])

        for style in TextStyle.allCases {
            let control = StyleControl(style: style)
            control.addAction(
                UIAction { [weak self] _ in
                    guard let self, selected != style else { return }
                    onSelection?(style)
                }, for: .touchUpInside)
            controls[style] = control
            stack.addArrangedSubview(control)
        }
    }

    required init?(coder: NSCoder) { fatalError("Programmatic selector") }

    func configure(background: RGB, highlight: RGB) {
        let next = Palette(background: background, highlight: highlight)
        guard palette != next else { return }
        palette = next
        // The solid surface isolates the text from detail in the keyboard photograph.
        backgroundColor = background.color
        for style in TextStyle.allCases { update(style) }
    }

    func select(_ style: TextStyle) {
        guard selected != style else { return }
        let previous = selected
        selected = style
        update(previous)
        update(style)
        needsReveal = true
        setNeedsLayout()
    }

    private func update(_ style: TextStyle) {
        guard let palette, let control = controls[style] else { return }
        let active = selected == style
        let surface = active ? palette.highlight : palette.background
        let ink = surface.contrastingInk
        control.isSelected = active
        control.backgroundColor = active ? surface.color : .clear
        control.label.textColor = ink
        control.layer.borderWidth = active ? 2 : 0
        control.layer.borderColor = ink.cgColor
        control.accessibilityTraits = active ? [.button, .selected] : .button
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = scrollView.bounds.width
        guard width > 0, needsReveal || width != lastWidth else { return }
        scrollView.layoutIfNeeded()
        guard let control = controls[selected], control.bounds.width > 0 else { return }
        lastWidth = width
        needsReveal = false
        scrollView.scrollRectToVisible(control.convert(control.bounds, to: scrollView), animated: false)
    }
}

private final class StyleControl: UIControl {
    let label = UILabel()

    init(style: TextStyle) {
        super.init(frame: .zero)
        switch style {
        case .script: label.text = "Script"
        case .circle: label.text = "Circle"
        default: label.text = style.rawValue
        }
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textAlignment = .center
        label.numberOfLines = 1
        label.isUserInteractionEnabled = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        addSubview(label)
        layer.cornerRadius = 9
        isAccessibilityElement = true
        accessibilityLabel = label.text
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 6),
            label.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -6),
        ])
    }

    required init?(coder: NSCoder) { fatalError("Programmatic control") }

    override var intrinsicContentSize: CGSize {
        CGSize(width: ceil(label.intrinsicContentSize.width) + 24, height: 36)
    }
}

extension RGB {
    fileprivate var contrastingInk: UIColor {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        return luminance > 0.179 ? .black : .white
    }
}
