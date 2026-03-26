import SwiftUI

// MARK: - Refined Animation System
// Following UX Art Director recommendations for performance and accessibility

struct RefinedAnimations {
    // MARK: - Standardized Durations
    static let durations = Durations()

    struct Durations {
        let instant: Double = 0.0
        let fast: Double = 0.15      // 150ms - Micro interactions
        let normal: Double = 0.25    // 250ms - Standard transitions
        let slow: Double = 0.35      // 350ms - Complex animations
    }

    // MARK: - Animation Presets
    static let presets = Presets()

    struct Presets {
        // Basic animations
        let instant = Animation.linear(duration: 0.0)
        let fast = Animation.easeInOut(duration: durations.fast)
        let normal = Animation.easeInOut(duration: durations.normal)
        let slow = Animation.easeInOut(duration: durations.slow)

        // Specialized animations
        let hover = Animation.easeOut(duration: 0.2)
        let spring = Animation.spring(response: 0.3, dampingFraction: 0.7)
        let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.6)
        let smooth = Animation.interpolatingSpring(stiffness: 100, damping: 15)

        // Page transitions
        let pageIn = Animation.easeOut(duration: durations.normal)
        let pageOut = Animation.easeIn(duration: durations.fast)

        // Modal animations
        let modalPresent = Animation.spring(response: 0.35, dampingFraction: 0.8)
        let modalDismiss = Animation.easeIn(duration: durations.fast)
    }

    // MARK: - Reduced Motion Support
    static func animation(
        _ animation: Animation?,
        reduceMotion: Bool
    ) -> Animation? {
        reduceMotion ? .linear(duration: 0.0) : animation
    }
}

// MARK: - Subtle Hover Effects
struct SubtleHoverEffect: ViewModifier {
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .opacity(isHovered ? 0.9 : 1.0)
            .animation(
                RefinedAnimations.animation(
                    RefinedAnimations.presets.hover,
                    reduceMotion: reduceMotion
                ),
                value: isHovered
            )
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// MARK: - Refined File Transfer Animation
struct RefinedFileTransferAnimation: View {
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 1.0
    @State private var scale: CGFloat = 1.0
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    let fileName: String
    let isUploading: Bool
    let progress: Double

    var body: some View {
        VStack(spacing: 20) {
            // File icon with subtle animation
            ZStack {
                // Background circle
                Circle()
                    .fill(NNGDesignSystemEnhanced.colors.backgroundElevated2)
                    .frame(width: 80, height: 80)

                // File icon
                Image(systemName: isUploading ? "doc.fill" : "checkmark.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(
                        isUploading ? NNGDesignSystemEnhanced.colors.primary : NNGDesignSystemEnhanced.colors.success
                    )
                    .scaleEffect(scale)
                    .opacity(opacity)
            }
            .offset(y: offset)

            // File name
            Text(fileName)
                .font(NNGDesignSystemEnhanced.typography.bodyDefault)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textPrimary)

            // Progress bar
            if isUploading {
                EnhancedProgressBar(value: progress, label: "Uploading...")
                    .frame(width: 200)
            } else {
                Text("Upload Complete")
                    .font(NNGDesignSystemEnhanced.typography.labelDefault)
                    .foregroundColor(NNGDesignSystemEnhanced.colors.success)
            }
        }
        .onAppear {
            if !reduceMotion && isUploading {
                withAnimation(
                    Animation
                        .easeInOut(duration: 1.0)
                        .repeatForever(autoreverses: true)
                ) {
                    offset = -10
                    scale = 1.1
                }
            }
        }
        .onChange(of: isUploading) { newValue in
            if !newValue {
                // Success animation
                withAnimation(RefinedAnimations.presets.spring) {
                    offset = 0
                    scale = 1.2
                    opacity = 1.0
                }

                // Settle animation
                withAnimation(RefinedAnimations.presets.slow.delay(0.2)) {
                    scale = 1.0
                }
            }
        }
    }
}

// MARK: - Loading State Animation
struct RefinedLoadingAnimation: View {
    @State private var rotation: Double = 0
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        ZStack {
            // Background circle
            Circle()
                .stroke(
                    NNGDesignSystemEnhanced.colors.backgroundElevated2,
                    lineWidth: 3
                )
                .frame(width: 40, height: 40)

            // Animated arc
            Circle()
                .trim(from: 0, to: 0.7)
                .stroke(
                    NNGDesignSystemEnhanced.colors.gradientPrimary,
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                .frame(width: 40, height: 40)
                .rotationEffect(Angle(degrees: rotation))
                .onAppear {
                    if !reduceMotion {
                        withAnimation(
                            Animation
                                .linear(duration: 1.0)
                                .repeatForever(autoreverses: false)
                        ) {
                            rotation = 360
                        }
                    }
                }
        }
    }
}

// MARK: - Success Celebration (Subtle)
struct SubtleSuccessAnimation: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        ZStack {
            // Success checkmark
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(NNGDesignSystemEnhanced.colors.success)
                .scaleEffect(scale)
                .opacity(opacity)
        }
        .onAppear {
            if !reduceMotion {
                // Entrance animation
                withAnimation(RefinedAnimations.presets.spring) {
                    scale = 1.0
                    opacity = 1.0
                }

                // Pulse effect
                withAnimation(
                    RefinedAnimations.presets.slow
                        .delay(0.3)
                ) {
                    scale = 1.1
                }

                withAnimation(
                    RefinedAnimations.presets.normal
                        .delay(0.65)
                ) {
                    scale = 1.0
                }
            } else {
                // Instant appearance for reduced motion
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}

// MARK: - Page Transition
struct PageTransition: ViewModifier {
    let isPresented: Bool
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isPresented ? 1 : 0)
            .offset(x: isPresented ? 0 : 20)
            .animation(
                RefinedAnimations.animation(
                    isPresented ? RefinedAnimations.presets.pageIn : RefinedAnimations.presets.pageOut,
                    reduceMotion: reduceMotion
                ),
                value: isPresented
            )
    }
}

// MARK: - Skeleton Loading
struct SkeletonLoadingAnimation: View {
    @State private var isAnimating = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    let width: CGFloat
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
                .opacity(isAnimating ? 0.6 : 1.0)
            )
            .frame(width: width, height: height)
            .onAppear {
                if !reduceMotion {
                    withAnimation(
                        Animation
                            .easeInOut(duration: 1.5)
                            .repeatForever(autoreverses: true)
                    ) {
                        isAnimating = true
                    }
                }
            }
    }
}

// MARK: - Interaction Feedback
struct InteractionFeedback: ViewModifier {
    @State private var isPressed = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.98 : 1.0)
            .brightness(isPressed ? -0.1 : 0)
            .animation(
                RefinedAnimations.animation(
                    RefinedAnimations.presets.fast,
                    reduceMotion: reduceMotion
                ),
                value: isPressed
            )
            .onLongPressGesture(
                minimumDuration: 0,
                maximumDistance: .infinity,
                pressing: { pressing in
                    isPressed = pressing
                },
                perform: {}
            )
    }
}

// MARK: - Modal Presentation
struct ModalPresentation: ViewModifier {
    let isPresented: Bool
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPresented ? 1 : 0.9)
            .opacity(isPresented ? 1 : 0)
            .blur(radius: isPresented ? 0 : 10)
            .animation(
                RefinedAnimations.animation(
                    isPresented ? RefinedAnimations.presets.modalPresent : RefinedAnimations.presets.modalDismiss,
                    reduceMotion: reduceMotion
                ),
                value: isPresented
            )
    }
}

// MARK: - View Extensions
extension View {
    func subtleHover() -> some View {
        self.modifier(SubtleHoverEffect())
    }

    func pageTransition(isPresented: Bool) -> some View {
        self.modifier(PageTransition(isPresented: isPresented))
    }

    func interactionFeedback() -> some View {
        self.modifier(InteractionFeedback())
    }

    func modalPresentation(isPresented: Bool) -> some View {
        self.modifier(ModalPresentation(isPresented: isPresented))
    }
}