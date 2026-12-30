import SwiftUI

// MARK: - Chrome Cybersigilism Design Tokens

enum Design {
    // Primary Chrome-First Material Palette
    static let polishedSilver = Color(hex: 0xE5E5E8)
    static let liquidChrome = Color(hex: 0xB9B9C2)
    static let titanium = Color(hex: 0x85858F)
    static let gunmetal = Color(hex: 0x35353C)
    static let surfaceElevated = Color(hex: 0x1A1A1E)
    static let surface = Color(hex: 0x121215)
    static let obsidian = Color(hex: 0x0A0A0C)
    static let pureWhite = Color(hex: 0xFAFAFA)
    static let destructive = Color(hex: 0xD9535E)

    // Semantic aliases
    static let accent = polishedSilver
    static let textPrimary = pureWhite
    static let textSecondary = liquidChrome
    static let textMuted = titanium
    static let hairline = Color.white.opacity(0.09)

    // Metallic Gradients (specular highlights + dark reflection bands)
    static let chromeSheen = LinearGradient(
        stops: [
            .init(color: Color(hex: 0xFAFAFA), location: 0.0),
            .init(color: Color(hex: 0xB9B9C2), location: 0.28),
            .init(color: Color(hex: 0x4A4A53), location: 0.52),
            .init(color: Color(hex: 0xE5E5E8), location: 0.78),
            .init(color: Color(hex: 0x85858F), location: 1.0),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let plateBackground = LinearGradient(
        colors: [Color(hex: 0x1A1A1E), Color(hex: 0x0F0F12)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroVignette = RadialGradient(
        colors: [Color(hex: 0x1E1E24), Color(hex: 0x0A0A0C)],
        center: .center,
        startRadius: 20,
        endRadius: 240
    )

    // Subtle editorial corner scale
    static let radiusSM: CGFloat = 6
    static let radiusMD: CGFloat = 12
    static let radiusLG: CGFloat = 18

    // Editorial Typography (SF Pro + New York serif contrast — Dynamic Type ready)
    static func editorialTitle(_ size: CGFloat = 30, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func display(_ size: CGFloat = 24, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func sectionTitle(_ size: CGFloat = 19, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func body(_ style: Font.TextStyle = .subheadline) -> Font {
        .system(style, design: .default)
    }

    static func meta(_ size: CGFloat = 12, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

// MARK: - Editorial Components

struct CategoryBar<Value: Hashable>: View {
    let values: [Value]
    @Binding var selected: Value
    let title: (Value) -> String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(values, id: \.self) { value in
                    let isSelected = selected == value
                    Button {
                        if reduceMotion {
                            selected = value
                        } else {
                            withAnimation(.easeOut(duration: 0.16)) { selected = value }
                        }
                    } label: {
                        Text(title(value))
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .foregroundStyle(isSelected ? Design.obsidian : Design.liquidChrome)
                            .background(
                                isSelected ? AnyShapeStyle(Design.chromeSheen) : AnyShapeStyle(Design.surface),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .strokeBorder(
                                        isSelected ? Color.white.opacity(0.6) : Design.hairline,
                                        lineWidth: 0.8
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: isSelected)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

struct EditorialHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(Design.sectionTitle(21, weight: .medium))
                    .foregroundStyle(Design.pureWhite)
                Spacer()
                if let subtitle {
                    Text(subtitle)
                        .font(Design.meta(12))
                        .foregroundStyle(Design.titanium)
                }
            }
            Rectangle()
                .fill(Design.hairline)
                .frame(height: 0.8)
        }
    }
}

struct ChromeOrnamentDivider: View {
    var body: some View {
        Image("ChromeDivider")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity, maxHeight: 16)
            .opacity(0.75)
            .accessibilityHidden(true)
    }
}

struct ChromeBadge: View {
    let text: String
    var prominent = false

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .foregroundStyle(prominent ? Design.obsidian : Design.polishedSilver)
            .background(
                prominent ? AnyShapeStyle(Design.chromeSheen) : AnyShapeStyle(Design.surfaceElevated),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        prominent ? Color.white.opacity(0.55) : Design.hairline,
                        lineWidth: 0.75
                    )
            )
    }
}

struct ChromeBanner: View {
    let text: String
    var systemImage: String = "info.circle"

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.footnote)
                .foregroundStyle(Design.polishedSilver)
            Text(text)
                .font(.footnote)
                .foregroundStyle(Design.liquidChrome)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: Design.radiusMD))
        .overlay(
            RoundedRectangle(cornerRadius: Design.radiusMD)
                .strokeBorder(Design.hairline, lineWidth: 0.8)
        )
    }
}

struct ChromeEmptyState: View {
    let title: String
    let message: String
    var useSigil = true

    var body: some View {
        VStack(spacing: 14) {
            if useSigil {
                Image("FontBatSigil")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 58)
                    .opacity(0.5)
            }
            Text(title)
                .font(Design.sectionTitle(18, weight: .medium))
                .foregroundStyle(Design.pureWhite)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Design.titanium)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: Design.radiusMD))
        .overlay(
            RoundedRectangle(cornerRadius: Design.radiusMD)
                .strokeBorder(Design.hairline, lineWidth: 0.8)
        )
    }
}

struct ChromeLoadingView: View {
    var label: String = "Loading"

    var body: some View {
        VStack(spacing: 10) {
            ProgressView()
                .tint(Design.polishedSilver)
            Text(label)
                .font(.caption)
                .foregroundStyle(Design.titanium)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

// MARK: - Button Styles

struct ChromePrimaryButtonStyle: ButtonStyle {
    var compact = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, compact ? 16 : 22)
            .padding(.vertical, compact ? 10 : 13)
            .foregroundStyle(isEnabled ? Design.obsidian : Design.titanium)
            .background(
                isEnabled ? AnyShapeStyle(Design.chromeSheen) : AnyShapeStyle(Design.surfaceElevated),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        isEnabled ? Color.white.opacity(0.55) : Design.hairline,
                        lineWidth: 0.8
                    )
            )
            .opacity(configuration.isPressed ? 0.84 : 1)
    }
}

struct ChromeSecondaryButtonStyle: ButtonStyle {
    var compact = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, compact ? 16 : 22)
            .padding(.vertical, compact ? 10 : 13)
            .foregroundStyle(isEnabled ? Design.pureWhite : Design.titanium)
            .background(
                configuration.isPressed ? Design.surfaceElevated : Design.surface,
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(Design.hairline, lineWidth: 0.9)
            )
    }
}

// MARK: - Surface Helpers

struct ChromeCardModifier: ViewModifier {
    var cornerRadius: CGFloat = Design.radiusMD
    var elevated = false

    func body(content: Content) -> some View {
        content
            .background(
                elevated ? AnyShapeStyle(Design.surfaceElevated) : AnyShapeStyle(Design.surface),
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Design.hairline, lineWidth: 0.8)
            )
    }
}

extension View {
    func chromeCard(cornerRadius: CGFloat = Design.radiusMD, elevated: Bool = false) -> some View {
        modifier(ChromeCardModifier(cornerRadius: cornerRadius, elevated: elevated))
    }

    func chromeScreenBackground() -> some View {
        background(Design.obsidian.ignoresSafeArea())
    }
}

// MARK: - Custom Navigation Tab Bar with Original Vector Icons

struct ChromeTabBar: View {
    @Binding var selection: AppCoordinator.Tab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Item: Identifiable {
        let tab: AppCoordinator.Tab
        let label: String
        let icon: String
        var id: AppCoordinator.Tab { tab }
    }

    private let items: [Item] = [
        Item(tab: .home, label: "Home", icon: "NavHome"),
        Item(tab: .fonts, label: "Fonts", icon: "NavFonts"),
        Item(tab: .keyboard, label: "Keyboard", icon: "NavKeyboard"),
        Item(tab: .themes, label: "Themes", icon: "NavThemes"),
        Item(tab: .studio, label: "My Studio", icon: "NavStudio"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Design.hairline)
                .frame(height: 0.8)
            HStack(spacing: 0) {
                ForEach(items) { item in
                    let active = selection == item.tab
                    Button {
                        if reduceMotion {
                            selection = item.tab
                        } else {
                            withAnimation(.easeOut(duration: 0.16)) { selection = item.tab }
                        }
                    } label: {
                        VStack(spacing: 5) {
                            Image(item.icon)
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 22, height: 22)
                                .foregroundStyle(active ? Design.pureWhite : Design.titanium)
                            Text(item.label)
                                .font(.caption2.weight(active ? .semibold : .regular))
                                .foregroundStyle(active ? Design.pureWhite : Design.titanium)
                                .lineLimit(1)
                            Circle()
                                .fill(active ? Design.pureWhite : .clear)
                                .frame(width: 3, height: 3)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 9)
                        .padding(.bottom, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.label)
                    .accessibilityAddTraits(active ? .isSelected : [])
                    .sensoryFeedback(.selection, trigger: active)
                }
            }
            .padding(.horizontal, 6)
            .background(Design.obsidian.opacity(0.98))
        }
    }
}
