import SwiftUI

/// Design tokens, 60-30-10: background, surface, accent.
enum Theme: String, CaseIterable {
    case graphite, glass, neon

    var background: Color { Color(hex: [0x1C1C1E, 0x1A2847, 0x0B101A][i]) }
    var surface:    Color { Color(hex: [0x2C2C2E, 0x1F3A5C, 0x1A1033][i]) }
    var accent:     Color { Color(hex: [0xFF9500, 0x64D2FF, 0xB4FF72][i]) }
    var onAccent:   Color { Color(hex: [0xFFFFFF, 0x001A33, 0x0B101A][i]) }
    var text:       Color { Color(hex: [0xFFFFFF, 0xFFFFFF, 0xF2F4FA][i]) }
    var secondaryText: Color { Color(hex: [0x98989E, 0x9ECFEA, 0xBBB7D0][i]) }
    var error:      Color { Color(hex: [0xFF453A, 0xFF375F, 0xFFB4AB][i]) }
    var scheme: ColorScheme { .dark }
    var settingsLabel: String {
        switch self {
        case .graphite: "Graphite"
        case .glass:    "Liquid\nGlass"
        case .neon:     "Neon"
        }
    }
    private var i: Int { Self.allCases.firstIndex(of: self)! }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red:   Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8  & 0xFF) / 255,
            blue:  Double(hex       & 0xFF) / 255
        )
    }
}

extension EnvironmentValues {
    @Entry var theme = Theme.graphite
}

// MARK: - Raised surface

/// Card / panel surface. Graphite = dark shadow, Glass = Liquid Glass, Neon = glowing panel.
struct Raised: ViewModifier {
    @Environment(\.theme) private var theme
    var radius: CGFloat = 16
    var selected = false
    var fill: Color?

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        switch theme {
        case .graphite:
            content
                .background(
                    shape.fill(fill ?? theme.surface)
                        .shadow(color: .white.opacity(0.04), radius: 5, x: -3, y: -3)
                        .shadow(color: .black.opacity(0.4),  radius: 8, x:  4, y:  4)
                )
                .overlay(shape.strokeBorder(
                    selected ? theme.accent : theme.text.opacity(0.12),
                    lineWidth: selected ? 3 : 1
                ))

        case .glass:
            if #available(iOS 26.0, *) {
                content
                    .glassEffect(.regular, in: shape)
                    .overlay(shape.strokeBorder(
                        selected ? theme.accent : .white.opacity(0.12),
                        lineWidth: selected ? 3 : 1
                    ))
            } else {
                content
                    .background(shape.fill(fill ?? theme.surface))
                    .overlay(shape.strokeBorder(
                        selected ? theme.accent : .white.opacity(0.2),
                        lineWidth: selected ? 3 : 1
                    ))
            }

        case .neon:
            content
                .background(
                    shape.fill(fill ?? theme.surface)
                        .shadow(color: theme.accent.opacity(0.15), radius: 14, x: 0, y: 0)
                        .shadow(color: .black.opacity(0.5),         radius:  6, x: 4, y: 4)
                )
                .overlay(shape.strokeBorder(
                    selected ? theme.accent : theme.text.opacity(0.1),
                    lineWidth: selected ? 2 : 1
                ))
                .shadow(color: selected ? theme.accent.opacity(0.35) : .clear, radius: 10)
        }
    }
}

// MARK: - SoftButton

struct SoftButton: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    var radius: CGFloat = 16
    var selected = false
    var fill: Color?

    func makeBody(configuration: Configuration) -> some View {
        styledLabel(configuration: configuration)
    }

    @ViewBuilder
    private func styledLabel(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        switch theme {

        case .graphite:
            let pressed = configuration.isPressed
            configuration.label
                .background(
                    // Invert shadows when pressed to create a sunken/inset effect
                    shape.fill(fill ?? (pressed ? theme.surface.opacity(0.75) : theme.surface))
                        .shadow(
                            color: pressed ? .black.opacity(0.6)   : .white.opacity(0.05),
                            radius: pressed ? 3 : 5,
                            x: pressed ?  2 : -3, y: pressed ?  2 : -3)
                        .shadow(
                            color: pressed ? .white.opacity(0.03)  : .black.opacity(0.5),
                            radius: pressed ? 2 : 8,
                            x: pressed ? -2 :  4, y: pressed ? -2 :  4)
                )
                .overlay(shape.strokeBorder(
                    selected ? theme.accent : theme.text.opacity(pressed ? 0.04 : 0.1),
                    lineWidth: selected ? 3 : 1
                ))
                .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
                .opacity(enabled ? 1 : 0.45)

        case .glass:
            if #available(iOS 26.0, *) {
                configuration.label
                    .glassEffect(glassConfig(fill: fill, selected: selected).interactive(), in: shape)
                    .overlay(shape.strokeBorder(
                        selected ? theme.accent : .white.opacity(0.2),
                        lineWidth: selected ? 3 : 1
                    ))
                    .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
                    .opacity(enabled ? 1 : 0.45)
            } else {
                configuration.label
                    .background(shape.fill(fill ?? theme.surface))
                    .overlay(shape.strokeBorder(
                        selected ? theme.accent : .white.opacity(0.2),
                        lineWidth: selected ? 3 : 1
                    ))
                    .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
                    .opacity(enabled ? 1 : 0.45)
            }

        case .neon:
            configuration.label
                .background(
                    ZStack {
                        shape.fill(fill ?? theme.surface)
                        // Glow ring for selected / filled (accent) buttons
                        if selected || fill != nil {
                            shape.stroke(theme.accent.opacity(0.6), lineWidth: 1).blur(radius: 6)
                        }
                    }
                )
                .overlay(shape.strokeBorder(
                    selected ? theme.accent : theme.text.opacity(0.15),
                    lineWidth: selected ? 2 : 1
                ))
                .shadow(color: (selected || fill != nil) ? theme.accent.opacity(0.4) : .clear, radius: 10)
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
                .opacity(enabled ? 1 : 0.45)
        }
    }

    @available(iOS 26.0, *)
    private func glassConfig(fill: Color?, selected: Bool) -> Glass {
        if let f = fill       { return Glass.regular.tint(f) }
        if selected           { return Glass.regular.tint(theme.accent.opacity(0.4)) }
        return Glass.regular
    }
}

// MARK: - LogoMark

/// App icon displayed as the in-app logo.
/// Reads the compiled icon filename from the bundle's CFBundleIconFiles — automatically
/// picks up any future icon change without touching this code.
struct LogoMark: View {
    var tile: CGFloat = 16

    var body: some View {
        let size = tile * 2 + tile / 8   // matches original 2×2 tile grid footprint
        Image(uiImage: Self.bundleIcon() ?? UIImage())
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .accessibilityHidden(true)
    }

    /// Loads the highest-resolution compiled app icon from the bundle.
    /// Xcode regenerates CFBundleIconFiles from AppIcon.appiconset at every build,
    /// so this resolves automatically when the app icon is replaced.
    private static func bundleIcon() -> UIImage? {
        // "CFBundleIcons~ipad" has a larger icon (76×76 pt); fall back to the universal key.
        for key in ["CFBundleIcons~ipad", "CFBundleIcons"] {
            if let dict    = Bundle.main.infoDictionary?[key] as? [String: Any],
               let primary = dict["CFBundlePrimaryIcon"] as? [String: Any],
               let files   = primary["CFBundleIconFiles"] as? [String],
               let name    = files.last,
               let img     = UIImage(named: name) {
                return img
            }
        }
        return nil
    }
}

// MARK: - RoomyType

/// Larger text where there is room in both directions; a larger user setting still wins.
struct RoomyType: ViewModifier {
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.verticalSizeClass) private var height

    func body(content: Content) -> some View {
        let roomy = width == .regular && height == .regular
        content.dynamicTypeSize((roomy ? DynamicTypeSize.xLarge : .xSmall)...)
    }
}
