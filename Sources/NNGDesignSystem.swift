import SwiftUI

// MARK: - Nielsen Norman Group Design System
// Following NN/g usability heuristics and design principles
// Enhanced with WCAG AA compliance and premium visual design

// Redirect to enhanced design system
typealias NNGDesignSystem = NNGDesignSystemEnhanced

// Legacy support
struct NNGDesignSystemLegacy {
    // MARK: - Typography (Clear hierarchy)
    static let typography = Typography()

    struct Typography {
        // Display
        let displayLarge = Font.system(size: 32, weight: .bold, design: .default)
        let displayMedium = Font.system(size: 28, weight: .semibold, design: .default)

        // Headings
        let h1 = Font.system(size: 24, weight: .semibold, design: .default)
        let h2 = Font.system(size: 20, weight: .semibold, design: .default)
        let h3 = Font.system(size: 18, weight: .medium, design: .default)
        let h4 = Font.system(size: 16, weight: .medium, design: .default)

        // Body
        let bodyLarge = Font.system(size: 16, weight: .regular, design: .default)
        let bodyDefault = Font.system(size: 14, weight: .regular, design: .default)
        let bodySmall = Font.system(size: 13, weight: .regular, design: .default)

        // Labels
        let labelLarge = Font.system(size: 14, weight: .medium, design: .default)
        let labelDefault = Font.system(size: 12, weight: .medium, design: .default)
        let labelSmall = Font.system(size: 11, weight: .medium, design: .default)

        // Captions
        let caption = Font.system(size: 11, weight: .regular, design: .default)
        let captionBold = Font.system(size: 11, weight: .semibold, design: .default)
    }

    // MARK: - Colors (Accessibility compliant)
    static let colors = Colors()

    struct Colors {
        // Primary Palette
        let primary = Color(red: 0.0, green: 0.478, blue: 1.0) // Blue
        let primaryDark = Color(red: 0.0, green: 0.35, blue: 0.8)
        let primaryLight = Color(red: 0.4, green: 0.6, blue: 1.0)

        // Semantic Colors
        let success = Color(red: 0.2, green: 0.78, blue: 0.35)
        let warning = Color(red: 1.0, green: 0.6, blue: 0.0)
        let error = Color(red: 0.86, green: 0.2, blue: 0.27)
        let info = Color(red: 0.0, green: 0.58, blue: 0.83)

        // Neutral Colors (WCAG AA compliant) - DARK THEME
        let textPrimary = Color(red: 0.95, green: 0.95, blue: 0.95) // Light text for dark theme
        let textSecondary = Color(red: 0.7, green: 0.7, blue: 0.7)
        let textTertiary = Color(red: 0.5, green: 0.5, blue: 0.5)
        let textDisabled = Color(red: 0.35, green: 0.35, blue: 0.35)

        // Backgrounds - BLACK THEME
        let backgroundPrimary = Color.black // Pure black background
        let backgroundSecondary = Color(red: 0.05, green: 0.05, blue: 0.05) // Very dark gray
        let backgroundTertiary = Color(red: 0.1, green: 0.1, blue: 0.1) // Slightly lighter for contrast
        let surfaceElevated = Color(red: 0.11, green: 0.11, blue: 0.12)

        // Borders - DARK THEME
        let border = Color(red: 0.25, green: 0.25, blue: 0.27)
        let borderLight = Color(red: 0.2, green: 0.2, blue: 0.22)
        let borderDark = Color(red: 0.3, green: 0.3, blue: 0.32)

        // Interactive States - DARK THEME
        let hover = Color(red: 0.4, green: 0.6, blue: 1.0).opacity(0.15)
        let pressed = Color(red: 0.4, green: 0.6, blue: 1.0).opacity(0.25)
        let focus = Color(red: 0.4, green: 0.6, blue: 1.0).opacity(0.35)
    }

    // MARK: - Spacing (Consistent rhythm)
    static let spacing = Spacing()

    struct Spacing {
        let xxs: CGFloat = 2
        let xs: CGFloat = 4
        let sm: CGFloat = 8
        let md: CGFloat = 12
        let lg: CGFloat = 16
        let xl: CGFloat = 24
        let xxl: CGFloat = 32
        let xxxl: CGFloat = 48
    }

    // MARK: - Radii
    static let radius = Radius()

    struct Radius {
        let none: CGFloat = 0
        let xs: CGFloat = 2
        let sm: CGFloat = 4
        let md: CGFloat = 6
        let lg: CGFloat = 8
        let xl: CGFloat = 12
        let full: CGFloat = 9999
    }

    // MARK: - Shadows (Depth hierarchy)
    static let shadows = Shadows()

    struct Shadows {
        let none = Shadow(color: .clear, radius: 0, x: 0, y: 0)
        let sm = Shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)
        let md = Shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
        let lg = Shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
        let xl = Shadow(color: Color.black.opacity(0.14), radius: 12, x: 0, y: 6)

        struct Shadow {
            let color: Color
            let radius: CGFloat
            let x: CGFloat
            let y: CGFloat
        }
    }

    // MARK: - Animation (Consistent timing)
    static let animation = Animation()

    struct Animation {
        let fast = SwiftUI.Animation.easeInOut(duration: 0.15)
        let normal = SwiftUI.Animation.easeInOut(duration: 0.25)
        let slow = SwiftUI.Animation.easeInOut(duration: 0.35)
        let spring = SwiftUI.Animation.spring(response: 0.3, dampingFraction: 0.7)
    }
}

// MARK: - NN/g Component Library

// Primary Button (Clear affordance)
struct NNGPrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystem.typography.labelLarge)
            .foregroundColor(.white)
            .padding(.horizontal, NNGDesignSystem.spacing.lg)
            .padding(.vertical, NNGDesignSystem.spacing.md)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                    .fill(isEnabled ?
                          (configuration.isPressed ? NNGDesignSystem.colors.primaryDark : NNGDesignSystem.colors.primary) :
                          NNGDesignSystem.colors.textDisabled)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(NNGDesignSystem.animation.fast, value: configuration.isPressed)
    }
}

// Secondary Button
struct NNGSecondaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystem.typography.labelLarge)
            .foregroundColor(isEnabled ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textDisabled)
            .padding(.horizontal, NNGDesignSystem.spacing.lg)
            .padding(.vertical, NNGDesignSystem.spacing.md)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                    .stroke(isEnabled ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.border, lineWidth: 1.5)
                    .background(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                            .fill(configuration.isPressed ? NNGDesignSystem.colors.hover : Color.clear)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(NNGDesignSystem.animation.fast, value: configuration.isPressed)
    }
}

// Text Button
struct NNGTextButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystem.typography.labelDefault)
            .foregroundColor(configuration.isPressed ? NNGDesignSystem.colors.primaryDark : NNGDesignSystem.colors.primary)
            .padding(.horizontal, NNGDesignSystem.spacing.sm)
            .padding(.vertical, NNGDesignSystem.spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                    .fill(configuration.isPressed ? NNGDesignSystem.colors.hover : Color.clear)
            )
    }
}

// Card Component (Clear content grouping)
struct NNGCard<Content: View>: View {
    let content: () -> Content
    var padding: CGFloat = NNGDesignSystem.spacing.lg

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .background(NNGDesignSystem.colors.surfaceElevated)
            .cornerRadius(NNGDesignSystem.radius.lg)
            .shadow(
                color: NNGDesignSystem.shadows.md.color,
                radius: NNGDesignSystem.shadows.md.radius,
                x: NNGDesignSystem.shadows.md.x,
                y: NNGDesignSystem.shadows.md.y
            )
    }
}

// Compact Button for status bar CTAs
struct NNGStatusBarButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystem.typography.labelDefault)
            .foregroundColor(.white)
            .padding(.horizontal, NNGDesignSystem.spacing.md)
            .padding(.vertical, NNGDesignSystem.spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                    .fill(configuration.isPressed ? NNGDesignSystem.colors.primaryDark : NNGDesignSystem.colors.primary)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(NNGDesignSystem.animation.fast, value: configuration.isPressed)
    }
}

// Input Field (Clear feedback)
struct NNGTextField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var errorMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
            // Label
            Text(label)
                .font(NNGDesignSystem.typography.labelDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)

            // Input
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(NNGDesignSystem.typography.bodyDefault)
                .padding(NNGDesignSystem.spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .stroke(errorMessage != nil ? NNGDesignSystem.colors.error : NNGDesignSystem.colors.border, lineWidth: 1)
                        .background(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                .fill(NNGDesignSystem.colors.backgroundPrimary)
                        )
                )

            // Error message
            if let error = errorMessage {
                HStack(spacing: NNGDesignSystem.spacing.xs) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption)
                    Text(error)
                        .font(NNGDesignSystem.typography.caption)
                }
                .foregroundColor(NNGDesignSystem.colors.error)
            }
        }
    }
}

// Badge Component
struct NNGBadge: View {
    let text: String
    let type: BadgeType

    enum BadgeType {
        case `default`, primary, success, warning, error, info

        var backgroundColor: Color {
            switch self {
            case .default: return NNGDesignSystem.colors.backgroundTertiary
            case .primary: return NNGDesignSystem.colors.primary.opacity(0.1)
            case .success: return NNGDesignSystem.colors.success.opacity(0.1)
            case .warning: return NNGDesignSystem.colors.warning.opacity(0.1)
            case .error: return NNGDesignSystem.colors.error.opacity(0.1)
            case .info: return NNGDesignSystem.colors.info.opacity(0.1)
            }
        }

        var foregroundColor: Color {
            switch self {
            case .default: return NNGDesignSystem.colors.textSecondary
            case .primary: return NNGDesignSystem.colors.primary
            case .success: return NNGDesignSystem.colors.success
            case .warning: return NNGDesignSystem.colors.warning
            case .error: return NNGDesignSystem.colors.error
            case .info: return NNGDesignSystem.colors.info
            }
        }
    }

    var body: some View {
        Text(text)
            .font(NNGDesignSystem.typography.labelSmall)
            .foregroundColor(type.foregroundColor)
            .padding(.horizontal, NNGDesignSystem.spacing.sm)
            .padding(.vertical, NNGDesignSystem.spacing.xs)
            .background(
                Capsule()
                    .fill(type.backgroundColor)
            )
    }
}

// Progress Indicator
struct NNGProgressBar: View {
    let value: Double // 0.0 to 1.0
    let label: String?

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
            if let label = label {
                HStack {
                    Text(label)
                        .font(NNGDesignSystem.typography.labelDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    Spacer()
                    Text("\(Int(value * 100))%")
                        .font(NNGDesignSystem.typography.labelSmall)
                        .foregroundColor(NNGDesignSystem.colors.textTertiary)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.full)
                        .fill(NNGDesignSystem.colors.backgroundTertiary)
                        .frame(height: 6)

                    // Progress
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.full)
                        .fill(NNGDesignSystem.colors.primary)
                        .frame(width: geometry.size.width * value, height: 6)
                        .animation(NNGDesignSystem.animation.normal, value: value)
                }
            }
            .frame(height: 6)
        }
    }
}

// Alert/Notification Component
struct NNGAlert: View {
    let title: String
    let message: String?
    let type: AlertType
    let dismissible: Bool
    let onDismiss: (() -> Void)?

    enum AlertType {
        case info, success, warning, error

        var icon: String {
            switch self {
            case .info: return "info.circle.fill"
            case .success: return "checkmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .info: return NNGDesignSystem.colors.info
            case .success: return NNGDesignSystem.colors.success
            case .warning: return NNGDesignSystem.colors.warning
            case .error: return NNGDesignSystem.colors.error
            }
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: NNGDesignSystem.spacing.md) {
            Image(systemName: type.icon)
                .font(.title3)
                .foregroundColor(type.color)

            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                Text(title)
                    .font(NNGDesignSystem.typography.labelLarge)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                if let message = message {
                    Text(message)
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }
            }

            Spacer()

            if dismissible, let onDismiss = onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundColor(NNGDesignSystem.colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                .fill(type.color.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                        .stroke(type.color.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// Status Indicator Component
struct StatusIndicator: View {
    let status: StatusType
    let message: String

    enum StatusType {
        case loading, success, error, info

        var color: Color {
            switch self {
            case .loading: return NNGDesignSystem.colors.info
            case .success: return NNGDesignSystem.colors.success
            case .error: return NNGDesignSystem.colors.error
            case .info: return NNGDesignSystem.colors.info
            }
        }

        var icon: String {
            switch self {
            case .loading: return "hourglass"
            case .success: return "checkmark.circle.fill"
            case .error: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            }
        }
    }

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.sm) {
            if status == .loading {
                ProgressView()
                    .scaleEffect(0.8)
                    .foregroundColor(status.color)
            } else {
                Image(systemName: status.icon)
                    .foregroundColor(status.color)
            }

            Text(message)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)
        }
        .padding(.horizontal, NNGDesignSystem.spacing.lg)
        .padding(.vertical, NNGDesignSystem.spacing.md)
    }
}

// Tab Component
struct NNGTabView<Content: View>: View {
    let tabs: [Tab]
    @Binding var selectedTab: Int
    @ViewBuilder let content: () -> Content

    struct Tab {
        let title: String
        let icon: String?
        let badge: Int?
    }

    var body: some View {
        VStack(spacing: 0) {
            // Tab Bar
            HStack(spacing: 0) {
                ForEach(tabs.indices, id: \.self) { index in
                    tabButton(for: tabs[index], at: index)
                }
            }
            .padding(.horizontal, NNGDesignSystem.spacing.lg)
            .padding(.vertical, NNGDesignSystem.spacing.md)
            .background(NNGDesignSystem.colors.backgroundSecondary)

            Divider()

            // Content
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func tabButton(for tab: Tab, at index: Int) -> some View {
        Button {
            withAnimation(NNGDesignSystem.animation.normal) {
                selectedTab = index
            }
        } label: {
            HStack(spacing: NNGDesignSystem.spacing.sm) {
                if let icon = tab.icon {
                    Image(systemName: icon)
                        .font(.system(size: 16))
                }

                Text(tab.title)
                    .font(NNGDesignSystem.typography.labelLarge)

                if let badge = tab.badge, badge > 0 {
                    Text("\(badge)")
                        .font(NNGDesignSystem.typography.captionBold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(NNGDesignSystem.colors.error)
                        )
                }
            }
            .foregroundColor(selectedTab == index ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textSecondary)
            .padding(.horizontal, NNGDesignSystem.spacing.md)
            .padding(.vertical, NNGDesignSystem.spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                    .fill(selectedTab == index ? NNGDesignSystem.colors.primary.opacity(0.1) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}
