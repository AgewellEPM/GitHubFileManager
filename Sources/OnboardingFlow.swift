import SwiftUI

// MARK: - Onboarding Flow
// Progressive feature revelation for first-time users

struct OnboardingFlow: View {
    @Binding var showOnboarding: Bool
    @State private var currentStep = 0
    @State private var hasCompletedOnboarding = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    let steps = OnboardingStep.allSteps

    var body: some View {
        ZStack {
            // Background blur
            Color.black.opacity(0.8)
                .ignoresSafeArea()
                .onTapGesture {
                    // Allow tap to dismiss after completion
                    if hasCompletedOnboarding {
                        completeOnboarding()
                    }
                }

            // Onboarding content
            VStack(spacing: 0) {
                // Progress indicator
                OnboardingProgressBar(
                    currentStep: currentStep,
                    totalSteps: steps.count
                )
                .padding(.horizontal)
                .padding(.top)

                // Content area
                TabView(selection: $currentStep) {
                    ForEach(steps.indices, id: \.self) { index in
                        OnboardingStepView(step: steps[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.automatic)
                .animation(
                    reduceMotion ? nil : RefinedAnimations.presets.normal,
                    value: currentStep
                )

                // Navigation controls
                OnboardingNavigation(
                    currentStep: $currentStep,
                    totalSteps: steps.count,
                    onComplete: completeOnboarding,
                    onSkip: skipOnboarding
                )
                .padding()
            }
            .frame(maxWidth: 800, maxHeight: 600)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.xxl)
                    .fill(NNGDesignSystemEnhanced.colors.backgroundElevated1)
            )
            .glassMorphism(cornerRadius: NNGDesignSystemEnhanced.radius.xxl)
            .multiLayerShadow(NNGDesignSystemEnhanced.shadows.xl)
            .padding(40)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        withAnimation(RefinedAnimations.presets.normal) {
            showOnboarding = false
        }
        hasCompletedOnboarding = true
    }

    private func skipOnboarding() {
        completeOnboarding()
    }
}

// MARK: - Onboarding Step Model
struct OnboardingStep {
    let title: String
    let description: String
    let illustration: String
    let features: [Feature]
    let primaryAction: String?
    let secondaryAction: String?

    struct Feature {
        let icon: String
        let title: String
        let description: String
    }

    static let allSteps = [
        // Step 1: Welcome
        OnboardingStep(
            title: "Welcome to GitHubFileManager",
            description: "Your enterprise-grade GitHub repository management solution",
            illustration: "folder.badge.gearshape",
            features: [
                Feature(
                    icon: "lock.shield.fill",
                    title: "Enterprise Security",
                    description: "Military-grade encryption and quantum-safe cryptography"
                ),
                Feature(
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Advanced Analytics",
                    description: "AI-powered insights and performance monitoring"
                ),
                Feature(
                    icon: "person.3.fill",
                    title: "Team Collaboration",
                    description: "Built for teams of any size"
                )
            ],
            primaryAction: "Get Started",
            secondaryAction: nil
        ),

        // Step 2: Connect GitHub
        OnboardingStep(
            title: "Connect Your GitHub Account",
            description: "Securely authenticate with GitHub to manage your repositories",
            illustration: "link.circle.fill",
            features: [
                Feature(
                    icon: "checkmark.shield.fill",
                    title: "OAuth 2.0",
                    description: "Industry-standard secure authentication"
                ),
                Feature(
                    icon: "key.fill",
                    title: "Token Storage",
                    description: "Encrypted storage in macOS Keychain"
                ),
                Feature(
                    icon: "lock.fill",
                    title: "Privacy First",
                    description: "Your credentials never leave your device"
                )
            ],
            primaryAction: "Connect GitHub",
            secondaryAction: "I'll do this later"
        ),

        // Step 3: Core Features
        OnboardingStep(
            title: "Powerful Repository Management",
            description: "Everything you need to manage your GitHub projects",
            illustration: "square.grid.3x3.fill",
            features: [
                Feature(
                    icon: "magnifyingglass",
                    title: "Smart Search",
                    description: "Find repositories instantly with advanced filters"
                ),
                Feature(
                    icon: "arrow.up.doc.fill",
                    title: "Quick Upload",
                    description: "Upload projects with automatic git initialization"
                ),
                Feature(
                    icon: "clock.fill",
                    title: "Library System",
                    description: "Check out repositories like a library"
                )
            ],
            primaryAction: "Explore Features",
            secondaryAction: nil
        ),

        // Step 4: Enterprise Features
        OnboardingStep(
            title: "Enterprise-Grade Capabilities",
            description: "Advanced features for professional teams",
            illustration: "building.2.fill",
            features: [
                Feature(
                    icon: "shield.lefthalf.filled",
                    title: "Threat Detection",
                    description: "Real-time security monitoring and alerts"
                ),
                Feature(
                    icon: "link.badge.plus",
                    title: "Blockchain Audit",
                    description: "Immutable audit trail for compliance"
                ),
                Feature(
                    icon: "brain",
                    title: "AI Assistant",
                    description: "Intelligent code analysis and suggestions"
                )
            ],
            primaryAction: "View Enterprise Tools",
            secondaryAction: nil
        ),

        // Step 5: Customization
        OnboardingStep(
            title: "Make It Yours",
            description: "Customize the interface to match your workflow",
            illustration: "paintbrush.fill",
            features: [
                Feature(
                    icon: "moon.fill",
                    title: "Theme Options",
                    description: "Dark, light, and high-contrast modes"
                ),
                Feature(
                    icon: "keyboard",
                    title: "Keyboard Shortcuts",
                    description: "Customizable shortcuts for power users"
                ),
                Feature(
                    icon: "accessibility",
                    title: "Accessibility",
                    description: "WCAG AA compliant with reduced motion support"
                )
            ],
            primaryAction: "Open Settings",
            secondaryAction: nil
        ),

        // Step 6: Get Started
        OnboardingStep(
            title: "You're All Set!",
            description: "Start managing your repositories like a pro",
            illustration: "checkmark.seal.fill",
            features: [
                Feature(
                    icon: "questionmark.circle.fill",
                    title: "Help Center",
                    description: "Access tutorials and documentation"
                ),
                Feature(
                    icon: "bubble.left.and.bubble.right.fill",
                    title: "Community",
                    description: "Join our community for tips and support"
                ),
                Feature(
                    icon: "star.fill",
                    title: "Pro Tips",
                    description: "Discover advanced features as you go"
                )
            ],
            primaryAction: "Start Using App",
            secondaryAction: nil
        )
    ]
}

// MARK: - Onboarding Step View
struct OnboardingStepView: View {
    let step: OnboardingStep
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var animateFeatures = false

    var body: some View {
        VStack(spacing: NNGDesignSystemEnhanced.spacing.xl) {
            // Illustration
            Image(systemName: step.illustration)
                .font(.system(size: 80))
                .foregroundColor(NNGDesignSystemEnhanced.colors.primary)
                .padding(.top, NNGDesignSystemEnhanced.spacing.xxl)
                .scaleEffect(animateFeatures ? 1 : 0.8)
                .opacity(animateFeatures ? 1 : 0)

            // Title
            Text(step.title)
                .font(NNGDesignSystemEnhanced.typography.h1)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textPrimary)
                .multilineTextAlignment(.center)
                .opacity(animateFeatures ? 1 : 0)
                .offset(y: animateFeatures ? 0 : 20)

            // Description
            Text(step.description)
                .font(NNGDesignSystemEnhanced.typography.bodyDefault)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(NNGDesignSystemEnhanced.typography.lineHeightBody)
                .padding(.horizontal, NNGDesignSystemEnhanced.spacing.xxxl)
                .opacity(animateFeatures ? 1 : 0)
                .offset(y: animateFeatures ? 0 : 20)

            // Features
            VStack(spacing: NNGDesignSystemEnhanced.spacing.lg) {
                ForEach(step.features.indices, id: \.self) { index in
                    OnboardingFeatureRow(feature: step.features[index])
                        .opacity(animateFeatures ? 1 : 0)
                        .offset(x: animateFeatures ? 0 : -50)
                        .animation(
                            reduceMotion ? nil :
                                RefinedAnimations.presets.normal.delay(Double(index) * 0.1),
                            value: animateFeatures
                        )
                }
            }
            .padding(.horizontal, NNGDesignSystemEnhanced.spacing.xxxl)

            Spacer()
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : RefinedAnimations.presets.slow) {
                animateFeatures = true
            }
        }
        .onDisappear {
            animateFeatures = false
        }
    }
}

// MARK: - Onboarding Feature Row
struct OnboardingFeatureRow: View {
    let feature: OnboardingStep.Feature

    var body: some View {
        HStack(alignment: .top, spacing: NNGDesignSystemEnhanced.spacing.lg) {
            // Icon
            Image(systemName: feature.icon)
                .font(.system(size: NNGDesignSystemEnhanced.iconSize.lg))
                .foregroundColor(NNGDesignSystemEnhanced.colors.primary)
                .frame(width: 32, height: 32)

            // Content
            VStack(alignment: .leading, spacing: NNGDesignSystemEnhanced.spacing.xs) {
                Text(feature.title)
                    .font(NNGDesignSystemEnhanced.typography.labelLarge)
                    .foregroundColor(NNGDesignSystemEnhanced.colors.textPrimary)

                Text(feature.description)
                    .font(NNGDesignSystemEnhanced.typography.bodySmall)
                    .foregroundColor(NNGDesignSystemEnhanced.colors.textSecondary)
                    .lineSpacing(NNGDesignSystemEnhanced.typography.lineHeightBody)
            }

            Spacer()
        }
    }
}

// MARK: - Onboarding Progress Bar
struct OnboardingProgressBar: View {
    let currentStep: Int
    let totalSteps: Int

    var progress: Double {
        Double(currentStep + 1) / Double(totalSteps)
    }

    var body: some View {
        VStack(spacing: NNGDesignSystemEnhanced.spacing.sm) {
            // Step indicator
            HStack {
                Text("Step \(currentStep + 1) of \(totalSteps)")
                    .font(NNGDesignSystemEnhanced.typography.labelSmall)
                    .foregroundColor(NNGDesignSystemEnhanced.colors.textTertiary)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(NNGDesignSystemEnhanced.typography.labelSmall)
                    .foregroundColor(NNGDesignSystemEnhanced.colors.textTertiary)
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.full)
                        .fill(NNGDesignSystemEnhanced.colors.backgroundElevated2)
                        .frame(height: 4)

                    // Progress
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.full)
                        .fill(NNGDesignSystemEnhanced.colors.gradientPrimary)
                        .frame(width: geometry.size.width * progress, height: 4)
                        .animation(RefinedAnimations.presets.normal, value: progress)
                }
            }
            .frame(height: 4)
        }
    }
}

// MARK: - Onboarding Navigation
struct OnboardingNavigation: View {
    @Binding var currentStep: Int
    let totalSteps: Int
    let onComplete: () -> Void
    let onSkip: () -> Void

    var isLastStep: Bool {
        currentStep == totalSteps - 1
    }

    var isFirstStep: Bool {
        currentStep == 0
    }

    var body: some View {
        HStack {
            // Skip button
            if !isLastStep {
                Button("Skip") {
                    onSkip()
                }
                .buttonStyle(NNGTextButton())
                .opacity(0.6)
            }

            Spacer()

            // Navigation buttons
            HStack(spacing: NNGDesignSystemEnhanced.spacing.lg) {
                // Previous button
                if !isFirstStep {
                    Button(action: {
                        withAnimation(RefinedAnimations.presets.normal) {
                            currentStep -= 1
                        }
                    }) {
                        Label("Previous", systemImage: "chevron.left")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(EnhancedSecondaryButton())
                }

                // Next/Complete button
                Button(action: {
                    if isLastStep {
                        onComplete()
                    } else {
                        withAnimation(RefinedAnimations.presets.normal) {
                            currentStep += 1
                        }
                    }
                }) {
                    if isLastStep {
                        Text("Get Started")
                    } else {
                        Label("Next", systemImage: "chevron.right")
                            .labelStyle(.titleAndIcon)
                    }
                }
                .buttonStyle(EnhancedPrimaryButton())
            }
        }
    }
}

// Enhanced Secondary Button for Onboarding
struct EnhancedSecondaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NNGDesignSystemEnhanced.typography.labelLarge)
            .foregroundColor(isEnabled ? NNGDesignSystemEnhanced.colors.primary : NNGDesignSystemEnhanced.colors.textDisabled)
            .padding(.horizontal, NNGDesignSystemEnhanced.spacing.xl)
            .padding(.vertical, NNGDesignSystemEnhanced.spacing.md)
            .frame(minHeight: NNGDesignSystemEnhanced.touchTarget.minimum)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                    .stroke(
                        isEnabled ? NNGDesignSystemEnhanced.colors.primary : NNGDesignSystemEnhanced.colors.border,
                        lineWidth: 2
                    )
                    .background(
                        RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                            .fill(
                                isHovered ? NNGDesignSystemEnhanced.colors.hover : Color.clear
                            )
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.98 : (isHovered ? 1.02 : 1.0))
            .overlay(
                RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                    .stroke(
                        isFocused ? NNGDesignSystemEnhanced.colors.focus : Color.clear,
                        lineWidth: NNGDesignSystemEnhanced.focusStyle.ringWidth
                    )
                    .padding(-NNGDesignSystemEnhanced.focusStyle.ringOffset)
            )
            .animation(RefinedAnimations.presets.hover, value: isHovered)
            .animation(RefinedAnimations.presets.fast, value: configuration.isPressed)
            .onHover { hovering in
                isHovered = hovering
            }
            .focused($isFocused)
            .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Interactive Tooltips
struct InteractiveTooltip: View {
    let title: String
    let description: String
    let targetView: String
    @Binding var isVisible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystemEnhanced.spacing.sm) {
            Text(title)
                .font(NNGDesignSystemEnhanced.typography.labelLarge)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textPrimary)

            Text(description)
                .font(NNGDesignSystemEnhanced.typography.bodySmall)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textSecondary)
                .lineSpacing(NNGDesignSystemEnhanced.typography.lineHeightBody)

            Button("Got it") {
                withAnimation(RefinedAnimations.presets.fast) {
                    isVisible = false
                }
            }
            .buttonStyle(EnhancedPrimaryButton())
            .frame(maxWidth: .infinity)
        }
        .padding(NNGDesignSystemEnhanced.spacing.lg)
        .frame(maxWidth: 280)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                .fill(NNGDesignSystemEnhanced.colors.backgroundElevated2)
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.lg)
                        .stroke(NNGDesignSystemEnhanced.colors.border, lineWidth: 1)
                )
        )
        .multiLayerShadow(NNGDesignSystemEnhanced.shadows.lg)
    }
}

// MARK: - Feature Discovery Manager
class FeatureDiscoveryManager: ObservableObject {
    @Published var shouldShowOnboarding: Bool = false
    @Published var discoveredFeatures: Set<String> = []
    @Published var tooltipsToShow: [String] = []

    init() {
        checkOnboardingStatus()
    }

    private func checkOnboardingStatus() {
        let hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        shouldShowOnboarding = !hasCompletedOnboarding
    }

    func markFeatureDiscovered(_ feature: String) {
        discoveredFeatures.insert(feature)
        UserDefaults.standard.set(Array(discoveredFeatures), forKey: "discoveredFeatures")
    }

    func shouldShowTooltip(for feature: String) -> Bool {
        !discoveredFeatures.contains(feature)
    }
}

// MARK: - Simple Mode Toggle
struct SimpleModeToggle: View {
    @AppStorage("isSimpleMode") private var isSimpleMode = false

    var body: some View {
        HStack {
            Image(systemName: isSimpleMode ? "square.grid.2x2" : "square.grid.3x3")
                .foregroundColor(NNGDesignSystemEnhanced.colors.primary)

            Text(isSimpleMode ? "Simple Mode" : "Advanced Mode")
                .font(NNGDesignSystemEnhanced.typography.labelDefault)
                .foregroundColor(NNGDesignSystemEnhanced.colors.textPrimary)

            Toggle("", isOn: $isSimpleMode)
                .toggleStyle(SwitchToggleStyle())
                .labelsHidden()
        }
        .padding(NNGDesignSystemEnhanced.spacing.md)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.md)
                .fill(NNGDesignSystemEnhanced.colors.backgroundElevated1)
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystemEnhanced.radius.md)
                        .stroke(NNGDesignSystemEnhanced.colors.border, lineWidth: 1)
                )
        )
    }
}