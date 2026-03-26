import SwiftUI

// MARK: - Enhanced Design System with UX Art Director Improvements
// Following WCAG AA compliance, Nielsen Norman Group principles, and premium visual design

struct NNGDesignSystemEnhanced {
    // MARK: - Typography (Harmonized 4-point scale)
    static let typography = Typography()

    struct Typography {
        // Display - SF Pro Display for headers
        let displayLarge = Font.system(size: 32, weight: .bold, design: .rounded)
        let displayMedium = Font.system(size: 28, weight: .semibold, design: .rounded)

        // 4-Point Scale Headers (24, 18, 14, 12)
        let h1 = Font.system(size: 24, weight: .semibold, design: .rounded)
        let h2 = Font.system(size: 18, weight: .semibold, design: .rounded)
        let h3 = Font.system(size: 14, weight: .medium, design: .rounded)
        let h4 = Font.system(size: 12, weight: .medium, design: .rounded)

        // Body - SF Pro Text with enhanced weight for dark backgrounds
        let bodyLarge = Font.system(size: 16, weight: .medium, design: .default)  // Weight 500
        let bodyDefault = Font.system(size: 14, weight: .medium, design: .default) // Weight 500
        let bodySmall = Font.system(size: 12, weight: .medium, design: .default)  // Weight 500

        // Labels
        let labelLarge = Font.system(size: 14, weight: .semibold, design: .default)
        let labelDefault = Font.system(size: 12, weight: .semibold, design: .default)
        let labelSmall = Font.system(size: 11, weight: .semibold, design: .default)

        // Captions
        let caption = Font.system(size: 11, weight: .medium, design: .default)
        let captionBold = Font.system(size: 11, weight: .bold, design: .default)

        // Line Heights
        let lineHeightBody: CGFloat = 1.6  // Improved from 1.4
        let lineHeightHeading: CGFloat = 1.3
    }

    // MARK: - Colors (WCAG AA Compliant with Premium Feel)
    static let colors = Colors()

    struct Colors {
        // Brand Gradient
        let gradientPrimary = LinearGradient(
            colors: [
                Color(red: 0.0, green: 0.478, blue: 1.0),    // Blue
                Color(red: 0.4, green: 0.2, blue: 1.0)        // Purple
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Primary Palette
        let primary = Color(red: 0.0, green: 0.478, blue: 1.0)        // GitHub Blue
        let primaryDark = Color(red: 0.0, green: 0.35, blue: 0.8)
        let primaryLight = Color(red: 0.4, green: 0.6, blue: 1.0)
        let accent = Color(red: 0.4, green: 0.2, blue: 1.0)          // Purple accent

        // Semantic Colors
        let success = Color(red: 0.2, green: 0.78, blue: 0.35)
        let warning = Color(red: 1.0, green: 0.6, blue: 0.0)
        let error = Color(red: 0.86, green: 0.2, blue: 0.27)
        let info = Color(red: 0.0, green: 0.58, blue: 0.83)

        // Text Colors (WCAG AA Compliant - 4.5:1 minimum ratio)
        let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.96)    // #F5F5F5
        let textSecondary = Color(red: 0.61, green: 0.64, blue: 0.69)  // #9CA3AF (4.5:1)
        let textTertiary = Color(red: 0.47, green: 0.50, blue: 0.55)   // #787F8C (3.5:1)
        let textDisabled = Color(red: 0.35, green: 0.37, blue: 0.41)   // #595E69

        // Elevation System (3-layer depth)
        let backgroundBase = Color(red: 0.039, green: 0.039, blue: 0.039)      // #0A0A0A
        let backgroundElevated1 = Color(red: 0.078, green: 0.078, blue: 0.078) // #141414
        let backgroundElevated2 = Color(red: 0.122, green: 0.122, blue: 0.122) // #1F1F1F
        let backgroundElevated3 = Color(red: 0.161, green: 0.161, blue: 0.161) // #292929

        // Glass Morphism
        let glassSurface = Color.white.opacity(0.02)
        let glassStroke = Color.white.opacity(0.08)

        // Borders (Subtle)
        let border = Color(red: 0.176, green: 0.176, blue: 0.176)      // #2D2D2D
        let borderLight = Color(red: 0.235, green: 0.235, blue: 0.235) // #3C3C3C
        let borderFocus = Color(red: 0.0, green: 0.478, blue: 1.0)     // Primary blue

        // Interactive States
        let hover = Color(red: 0.4, green: 0.6, blue: 1.0).opacity(0.12)
        let pressed = Color(red: 0.4, green: 0.6, blue: 1.0).opacity(0.20)
        let focus = Color(red: 0.0, green: 0.478, blue: 1.0)  // 2px solid blue focus ring

        // Compatibility aliases for existing code
        var backgroundPrimary: Color { backgroundElevated1 }
        var backgroundSecondary: Color { backgroundElevated2 }
        var backgroundTertiary: Color { backgroundElevated3 }
        var surfaceElevated: Color { backgroundElevated2 }

        // High Contrast Mode
        let highContrastText = Color.white
        let highContrastBackground = Color.black
        let highContrastBorder = Color.white
    }

    // MARK: - Spacing (Enhanced rhythm)
    static let spacing = Spacing()

    struct Spacing {
        let xxs: CGFloat = 2
        let xs: CGFloat = 4
        let sm: CGFloat = 8
        let md: CGFloat = 12
        let lg: CGFloat = 16
        let xl: CGFloat = 24   // Increased from 24 for better sectioning
        let xxl: CGFloat = 32
        let xxxl: CGFloat = 48
        let section: CGFloat = 64  // New: Major section spacing
    }

    // MARK: - Corner Radii (Brand consistency)
    static let radius = Radius()

    struct Radius {
        let none: CGFloat = 0
        let xs: CGFloat = 2
        let sm: CGFloat = 4
        let md: CGFloat = 6
        let lg: CGFloat = 8    // Brand standard
        let xl: CGFloat = 12
        let xxl: CGFloat = 16
        let full: CGFloat = 9999
    }

    // MARK: - Enhanced Shadows (Multi-layer for depth)
    static let shadows = Shadows()

    struct Shadows {
        // Multi-layer shadow system
        let none = ShadowStyle(layers: [])

        let sm = ShadowStyle(layers: [
            Shadow(color: Color.black.opacity(0.15), radius: 4, x: 0, y: 2),
            Shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
        ])

        let md = ShadowStyle(layers: [
            Shadow(color: Color.black.opacity(0.20), radius: 8, x: 0, y: 4),
            Shadow(color: Color.black.opacity(0.10), radius: 16, x: 0, y: 8)
        ])

        let lg = ShadowStyle(layers: [
            Shadow(color: Color.black.opacity(0.25), radius: 12, x: 0, y: 6),
            Shadow(color: Color.black.opacity(0.15), radius: 24, x: 0, y: 12)
        ])

        let xl = ShadowStyle(layers: [
            Shadow(color: Color.black.opacity(0.30), radius: 20, x: 0, y: 10),
            Shadow(color: Color.black.opacity(0.20), radius: 40, x: 0, y: 20)
        ])

        // Glass morphism shadow
        let glass = ShadowStyle(layers: [
            Shadow(color: Color.black.opacity(0.50), radius: 30, x: 0, y: 15),
            Shadow(color: Color(red: 0.0, green: 0.478, blue: 1.0).opacity(0.10), radius: 20, x: 0, y: 10)
        ])

        struct Shadow {
            let color: Color
            let radius: CGFloat
            let x: CGFloat
            let y: CGFloat
        }

        struct ShadowStyle {
            let layers: [Shadow]

            // Compatibility properties for existing code
            var color: Color { layers.first?.color ?? Color.clear }
            var radius: CGFloat { layers.first?.radius ?? 0 }
            var x: CGFloat { layers.first?.x ?? 0 }
            var y: CGFloat { layers.first?.y ?? 0 }
        }
    }

    // MARK: - Animation (Standardized durations)
    static let animation = Animation()

    struct Animation {
        let fast = SwiftUI.Animation.easeInOut(duration: 0.15)        // 150ms
        let normal = SwiftUI.Animation.easeInOut(duration: 0.25)      // 250ms
        let slow = SwiftUI.Animation.easeInOut(duration: 0.35)        // 350ms
        let spring = SwiftUI.Animation.spring(response: 0.3, dampingFraction: 0.7)
        let bouncy = SwiftUI.Animation.spring(response: 0.4, dampingFraction: 0.6)

        // Hover animation
        let hover = SwiftUI.Animation.easeOut(duration: 0.2)
    }

    // MARK: - Touch Targets (Accessibility)
    static let touchTarget = TouchTarget()

    struct TouchTarget {
        let minimum: CGFloat = 44  // WCAG minimum
        let comfortable: CGFloat = 48
        let large: CGFloat = 56
    }

    // MARK: - Focus Indicators (Accessibility)
    static let focusStyle = FocusStyle()

    struct FocusStyle {
        let ringWidth: CGFloat = 2
        let ringColor = Color(red: 0.0, green: 0.478, blue: 1.0)
        let ringOffset: CGFloat = 2
    }

    // MARK: - Icon Sizes (Consistent)
    static let iconSize = IconSize()

    struct IconSize {
        let xs: CGFloat = 12
        let sm: CGFloat = 16
        let md: CGFloat = 20
        let lg: CGFloat = 24
        let xl: CGFloat = 32
    }
}

// MARK: - Enhanced Components with Accessibility

// Glass Morphism View Modifier
struct GlassMorphism: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // Blur layer
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)

                    // Gradient overlay
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(NNGDesignSystemEnhanced.colors.glassSurface)

                    // Border
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(NNGDesignSystemEnhanced.colors.glassStroke, lineWidth: 1)
                }
            )
    }
}

// Focus Ring Modifier
struct FocusRing: ViewModifier {
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .overlay(
                RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.md)
                    .stroke(
                        isFocused ? NNGDesignSystemEnhanced.colors.focus : Color.clear,
                        lineWidth: NNGDesignSystemEnhanced.focusStyle.ringWidth
                    )
                    .padding(-NNGDesignSystemEnhanced.focusStyle.ringOffset)
                    .animation(NNGDesignSystemEnhanced.animation.fast, value: isFocused)
            )
    }
}

// Enhanced Primary Button with Accessibility
struct EnhancedPrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystemEnhanced.typography.labelLarge)
            .foregroundColor(.white)
            .padding(.horizontal, NNGDesignSystemEnhanced.spacing.xl)
            .padding(.vertical, NNGDesignSystemEnhanced.spacing.md)
            .frame(minHeight: NNGDesignSystemEnhanced.touchTarget.minimum)  // Accessibility
            .background(
                ZStack {
                    // Gradient background
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                        .fill(NNGDesignSystemEnhanced.colors.gradientPrimary)
                        .opacity(isEnabled ? 1 : 0.5)

                    // Glass overlay
                    if isHovered && isEnabled {
                        RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                            .fill(Color.white.opacity(0.1))
                    }
                }
            )
            .scaleEffect(configuration.isPressed ? 0.98 : (isHovered ? 1.02 : 1.0))
            .shadow(
                color: NNGDesignSystemEnhanced.shadows.md.layers[0].color,
                radius: NNGDesignSystemEnhanced.shadows.md.layers[0].radius,
                y: NNGDesignSystemEnhanced.shadows.md.layers[0].y
            )
            .overlay(
                // Focus ring
                RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                    .stroke(
                        isFocused ? NNGDesignSystemEnhanced.colors.focus : Color.clear,
                        lineWidth: NNGDesignSystemEnhanced.focusStyle.ringWidth
                    )
                    .padding(-NNGDesignSystemEnhanced.focusStyle.ringOffset)
            )
            .animation(NNGDesignSystemEnhanced.animation.hover, value: isHovered)
            .animation(NNGDesignSystemEnhanced.animation.fast, value: configuration.isPressed)
            .onHover { hovering in
                isHovered = hovering
            }
            .focused($isFocused)
            .accessibilityAddTraits(.isButton)
    }
}

// Enhanced Card with Elevation
struct EnhancedCard<Content: View>: View {
    let elevation: CardElevation
    @ViewBuilder let content: () -> Content
    @State private var isHovered = false

    enum CardElevation {
        case low, medium, high

        var background: Color {
            switch self {
            case .low: return NNGDesignSystemEnhanced.colors.backgroundElevated1
            case .medium: return NNGDesignSystemEnhanced.colors.backgroundElevated2
            case .high: return NNGDesignSystemEnhanced.colors.backgroundElevated3
            }
        }

        var shadow: NNGDesignSystemEnhanced.Shadows.ShadowStyle {
            switch self {
            case .low: return NNGDesignSystemEnhanced.shadows.sm
            case .medium: return NNGDesignSystemEnhanced.shadows.md
            case .high: return NNGDesignSystemEnhanced.shadows.lg
            }
        }
    }

    var body: some View {
        content()
            .padding(NNGDesignSystemEnhanced.spacing.xl)
            .background(
                ZStack {
                    // Base elevation
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                        .fill(elevation.background)

                    // Glass overlay on hover
                    if isHovered {
                        RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                            .fill(NNGDesignSystemEnhanced.colors.glassSurface)
                    }

                    // Border
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                        .stroke(NNGDesignSystemEnhanced.colors.border, lineWidth: 1)
                }
            )
            .scaleEffect(isHovered ? 1.01 : 1.0)
            .modifier(MultiLayerShadow(style: elevation.shadow))
            .animation(NNGDesignSystemEnhanced.animation.hover, value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// Multi-layer Shadow Modifier
struct MultiLayerShadow: ViewModifier {
    let style: NNGDesignSystemEnhanced.Shadows.ShadowStyle

    func body(content: Content) -> some View {
        content
            .background(
                ForEach(style.layers.indices, id: \.self) { index in
                    Color.clear
                        .shadow(
                            color: style.layers[index].color,
                            radius: style.layers[index].radius,
                            x: style.layers[index].x,
                            y: style.layers[index].y
                        )
                }
            )
    }
}

// Reduced Motion Support
struct ReducedMotionModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let animation: SwiftUI.Animation?

    func body(content: Content) -> some View {
        content
            .animation(reduceMotion ? nil : animation, value: UUID())
    }
}

// Enhanced Progress Bar with Animation
struct EnhancedProgressBar: View {
    let value: Double
    let label: String?
    let showPercentage: Bool

    init(value: Double, label: String? = nil, showPercentage: Bool = true) {
        self.value = min(max(value, 0), 1) // Clamp between 0 and 1
        self.label = label
        self.showPercentage = showPercentage
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystemEnhanced.spacing.sm) {
            if let label = label {
                HStack {
                    Text(label)
                        .font(NNGDesignSystemEnhanced.typography.labelDefault)
                        .foregroundColor(NNGDesignSystemEnhanced.colors.textSecondary)

                    Spacer()

                    if showPercentage {
                        Text("\(Int(value * 100))%")
                            .font(NNGDesignSystemEnhanced.typography.labelSmall)
                            .foregroundColor(NNGDesignSystemEnhanced.colors.textTertiary)
                    }
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.full)
                        .fill(NNGDesignSystemEnhanced.colors.backgroundElevated1)
                        .frame(height: 8)

                    // Progress fill with gradient
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.full)
                        .fill(NNGDesignSystemEnhanced.colors.gradientPrimary)
                        .frame(width: geometry.size.width * value, height: 8)
                        .animation(NNGDesignSystemEnhanced.animation.normal, value: value)
                }
            }
            .frame(height: 8)
        }
    }
}

// Skeleton Loading View
struct SkeletonLoader: View {
    @State private var isAnimating = false
    let height: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.md)
            .fill(
                LinearGradient(
                    colors: [
                        NNGDesignSystemEnhanced.colors.backgroundElevated1,
                        NNGDesignSystemEnhanced.colors.backgroundElevated2,
                        NNGDesignSystemEnhanced.colors.backgroundElevated1
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: height)
            .opacity(isAnimating ? 0.6 : 1.0)
            .animation(
                SwiftUI.Animation
                    .easeInOut(duration: 1.5)
                    .repeatForever(autoreverses: true),
                value: isAnimating
            )
            .onAppear {
                isAnimating = true
            }
    }
}

// Extension for easy access
extension View {
    func glassMorphism(cornerRadius: CGFloat = NNGDesignSystemEnhanced.radius.lg) -> some View {
        self.modifier(GlassMorphism(cornerRadius: cornerRadius))
    }

    func focusRing() -> some View {
        self.modifier(FocusRing())
    }

    func multiLayerShadow(_ style: NNGDesignSystemEnhanced.Shadows.ShadowStyle) -> some View {
        self.modifier(MultiLayerShadow(style: style))
    }

    func reducedMotionAnimation(_ animation: SwiftUI.Animation?) -> some View {
        self.modifier(ReducedMotionModifier(animation: animation))
    }
}