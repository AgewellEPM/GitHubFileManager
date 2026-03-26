import SwiftUI
import Foundation

// MARK: - Theme Customization System
class ThemeCustomizer: ObservableObject {
    @Published var currentTheme: CustomTheme = CustomTheme.default
    @Published var previewMode = false

    // Card Settings
    @Published var cardOpacity: Double = 0.9
    @Published var cardTransparency: Double = 0.1
    @Published var cardBorderWidth: Double = 1.0
    @Published var cardCornerRadius: Double = 12.0
    @Published var enableBlurEffect = true

    // Shadow Settings
    @Published var shadowRadius: Double = 10.0
    @Published var shadowOpacity: Double = 0.3
    @Published var shadowColor = Color.black

    // Colors
    @Published var backgroundColor = Color(red: 0.11, green: 0.11, blue: 0.14)
    @Published var primaryColor = Color.blue
    @Published var secondaryColor = Color.purple
    @Published var accentColor = Color.cyan
    @Published var textPrimaryColor = Color.white
    @Published var textSecondaryColor = Color.gray

    // Typography
    @Published var fontScale: Double = 1.0
    @Published var fontWeight: Font.Weight = .regular
    @Published var useSystemFont = true
    @Published var customFontName = ""

    // Grid & Layout
    @Published var gridColumns = 3
    @Published var spacing: Double = 16.0
    @Published var animationSpeed: Double = 0.3

    // Glass Morphism
    @Published var glassIntensity: Double = 0.5
    @Published var glassBlur: Double = 20.0

    private let userDefaults = UserDefaults.standard
    private let themeKey = "SavedCustomTheme"

    init() {
        loadTheme()
    }

    func applyTheme() {
        currentTheme = CustomTheme(
            cardOpacity: cardOpacity,
            cardTransparency: cardTransparency,
            cardBorderWidth: cardBorderWidth,
            cardCornerRadius: cardCornerRadius,
            enableBlurEffect: enableBlurEffect,
            shadowRadius: shadowRadius,
            shadowOpacity: shadowOpacity,
            shadowColor: shadowColor,
            backgroundColor: backgroundColor,
            primaryColor: primaryColor,
            secondaryColor: secondaryColor,
            accentColor: accentColor,
            textPrimaryColor: textPrimaryColor,
            textSecondaryColor: textSecondaryColor,
            fontScale: fontScale,
            fontWeight: fontWeight,
            useSystemFont: useSystemFont,
            customFontName: customFontName,
            gridColumns: gridColumns,
            spacing: spacing,
            animationSpeed: animationSpeed,
            glassIntensity: glassIntensity,
            glassBlur: glassBlur
        )
        saveTheme()
    }

    func resetToDefault() {
        currentTheme = CustomTheme.default
        loadFromTheme(currentTheme)
    }

    func exportTheme() -> String {
        if let data = try? JSONEncoder().encode(currentTheme),
           let string = String(data: data, encoding: .utf8) {
            return string
        }
        return ""
    }

    func importTheme(_ json: String) {
        guard let data = json.data(using: .utf8),
              let theme = try? JSONDecoder().decode(CustomTheme.self, from: data) else { return }

        currentTheme = theme
        loadFromTheme(theme)
    }

    private func saveTheme() {
        if let data = try? JSONEncoder().encode(currentTheme) {
            userDefaults.set(data, forKey: themeKey)
        }
    }

    private func loadTheme() {
        if let data = userDefaults.data(forKey: themeKey),
           let theme = try? JSONDecoder().decode(CustomTheme.self, from: data) {
            currentTheme = theme
            loadFromTheme(theme)
        }
    }

    private func loadFromTheme(_ theme: CustomTheme) {
        cardOpacity = theme.cardOpacity
        cardTransparency = theme.cardTransparency
        cardBorderWidth = theme.cardBorderWidth
        cardCornerRadius = theme.cardCornerRadius
        enableBlurEffect = theme.enableBlurEffect
        shadowRadius = theme.shadowRadius
        shadowOpacity = theme.shadowOpacity
        shadowColor = theme.shadowColor
        backgroundColor = theme.backgroundColor
        primaryColor = theme.primaryColor
        secondaryColor = theme.secondaryColor
        accentColor = theme.accentColor
        textPrimaryColor = theme.textPrimaryColor
        textSecondaryColor = theme.textSecondaryColor
        fontScale = theme.fontScale
        fontWeight = theme.fontWeight
        useSystemFont = theme.useSystemFont
        customFontName = theme.customFontName
        gridColumns = theme.gridColumns
        spacing = theme.spacing
        animationSpeed = theme.animationSpeed
        glassIntensity = theme.glassIntensity
        glassBlur = theme.glassBlur
    }
}

struct CustomTheme: Codable {
    let cardOpacity: Double
    let cardTransparency: Double
    let cardBorderWidth: Double
    let cardCornerRadius: Double
    let enableBlurEffect: Bool
    let shadowRadius: Double
    let shadowOpacity: Double
    let shadowColor: Color
    let backgroundColor: Color
    let primaryColor: Color
    let secondaryColor: Color
    let accentColor: Color
    let textPrimaryColor: Color
    let textSecondaryColor: Color
    let fontScale: Double
    let fontWeight: Font.Weight
    let useSystemFont: Bool
    let customFontName: String
    let gridColumns: Int
    let spacing: Double
    let animationSpeed: Double
    let glassIntensity: Double
    let glassBlur: Double

    static let `default` = CustomTheme(
        cardOpacity: 0.9,
        cardTransparency: 0.1,
        cardBorderWidth: 1.0,
        cardCornerRadius: 12.0,
        enableBlurEffect: true,
        shadowRadius: 10.0,
        shadowOpacity: 0.3,
        shadowColor: .black,
        backgroundColor: Color(red: 0.11, green: 0.11, blue: 0.14),
        primaryColor: .blue,
        secondaryColor: .purple,
        accentColor: .cyan,
        textPrimaryColor: .white,
        textSecondaryColor: .gray,
        fontScale: 1.0,
        fontWeight: .regular,
        useSystemFont: true,
        customFontName: "",
        gridColumns: 3,
        spacing: 16.0,
        animationSpeed: 0.3,
        glassIntensity: 0.5,
        glassBlur: 20.0
    )
}

// Make Color Codable
extension Color: @retroactive Codable {
    enum CodingKeys: String, CodingKey {
        case red, green, blue, opacity
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let r = try container.decode(Double.self, forKey: .red)
        let g = try container.decode(Double.self, forKey: .green)
        let b = try container.decode(Double.self, forKey: .blue)
        let a = try container.decode(Double.self, forKey: .opacity)
        self.init(red: r, green: g, blue: b, opacity: a)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        NSColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        try container.encode(r, forKey: .red)
        try container.encode(g, forKey: .green)
        try container.encode(b, forKey: .blue)
        try container.encode(a, forKey: .opacity)
    }
}

// Make Font.Weight Codable
extension Font.Weight: @retroactive Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        switch rawValue {
        case "ultraLight": self = .ultraLight
        case "thin": self = .thin
        case "light": self = .light
        case "regular": self = .regular
        case "medium": self = .medium
        case "semibold": self = .semibold
        case "bold": self = .bold
        case "heavy": self = .heavy
        case "black": self = .black
        default: self = .regular
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .ultraLight: try container.encode("ultraLight")
        case .thin: try container.encode("thin")
        case .light: try container.encode("light")
        case .regular: try container.encode("regular")
        case .medium: try container.encode("medium")
        case .semibold: try container.encode("semibold")
        case .bold: try container.encode("bold")
        case .heavy: try container.encode("heavy")
        case .black: try container.encode("black")
        default: try container.encode("regular")
        }
    }
}

// MARK: - UI Customization Panel View
struct UICustomizationPanel: View {
    @StateObject private var customizer = ThemeCustomizer()
    @State private var selectedTab = 0
    @State private var showingExportSheet = false
    @State private var showingImportSheet = false
    @State private var importText = ""

    var body: some View {
        HStack(spacing: 0) {
            // Customization Panel
            customizationPanel
                .frame(width: 400)
                .background(Color.black.opacity(0.95))

            // Live Preview
            livePreviewArea
        }
        .sheet(isPresented: $showingExportSheet) {
            ExportThemeSheet(themeJSON: customizer.exportTheme())
        }
        .sheet(isPresented: $showingImportSheet) {
            ImportThemeSheet(onImport: customizer.importTheme)
        }
    }

    var customizationPanel: some View {
        VStack(spacing: 0) {
            // Header with clear hierarchy
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Theme Customization")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Spacer()

                    Button(action: { customizer.applyTheme() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Apply Changes")
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(customizer.primaryColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }

                Text("Customize the appearance of your GitHub File Manager")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: [Color.black.opacity(0.9), Color.black.opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            // Improved Tab Selection with visual feedback
            HStack(spacing: 2) {
                TabButton(title: "Cards", icon: "rectangle.stack", tag: 0, selection: $selectedTab)
                TabButton(title: "Colors", icon: "paintpalette", tag: 1, selection: $selectedTab)
                TabButton(title: "Text", icon: "textformat.abc", tag: 2, selection: $selectedTab)
                TabButton(title: "Effects", icon: "wand.and.stars", tag: 3, selection: $selectedTab)
                TabButton(title: "Layout", icon: "rectangle.grid.2x2", tag: 4, selection: $selectedTab)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.3))

            // Content based on selected tab
            ScrollView {
                VStack(spacing: 20) {
                    switch selectedTab {
                    case 0:
                        cardCustomization
                    case 1:
                        colorCustomization
                    case 2:
                        textCustomization
                    case 3:
                        effectsCustomization
                    case 4:
                        layoutCustomization
                    default:
                        EmptyView()
                    }
                }
                .padding()
            }

            // Improved Bottom Actions with better visual hierarchy
            HStack(spacing: 12) {
                Button(action: { showingExportSheet = true }) {
                    Label("Export", systemImage: "square.and.arrow.up")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)

                Button(action: { showingImportSheet = true }) {
                    Label("Import", systemImage: "square.and.arrow.down")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(action: { customizer.resetToDefault() }) {
                    Label("Reset to Defaults", systemImage: "arrow.counterclockwise")
                        .foregroundColor(.orange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderless)
            }
            .padding(16)
            .background(
                Color.black.opacity(0.5)
                    .overlay(
                        Rectangle()
                            .fill(Color.white.opacity(0.05))
                            .frame(height: 1),
                        alignment: .top
                    )
            )
        }
    }

    var cardCustomization: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Card Appearance", icon: "square.stack.3d.up")

            CustomSlider(
                label: "Opacity",
                value: $customizer.cardOpacity,
                range: 0...1,
                step: 0.1
            )

            CustomSlider(
                label: "Transparency",
                value: $customizer.cardTransparency,
                range: 0...1,
                step: 0.1
            )

            CustomSlider(
                label: "Border Width",
                value: $customizer.cardBorderWidth,
                range: 0...5,
                step: 0.5
            )

            CustomSlider(
                label: "Corner Radius",
                value: $customizer.cardCornerRadius,
                range: 0...30,
                step: 1
            )

            Toggle("Enable Blur Effect", isOn: $customizer.enableBlurEffect)
                .toggleStyle(SwitchToggleStyle())

            SectionHeader(title: "Shadow Settings", icon: "shadow")

            ColorPicker("Shadow Color", selection: $customizer.shadowColor)

            CustomSlider(
                label: "Shadow Radius",
                value: $customizer.shadowRadius,
                range: 0...30,
                step: 1
            )

            CustomSlider(
                label: "Shadow Opacity",
                value: $customizer.shadowOpacity,
                range: 0...1,
                step: 0.1
            )
        }
    }

    var colorCustomization: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionHeader(title: "Color Scheme", icon: "paintpalette")

            // Enhanced color pickers with visual preview
            VStack(spacing: 12) {
                EnhancedColorPicker(
                    label: "Background",
                    color: $customizer.backgroundColor,
                    description: "Main application background"
                )

                EnhancedColorPicker(
                    label: "Primary",
                    color: $customizer.primaryColor,
                    description: "Buttons and interactive elements",
                    backgroundColor: customizer.backgroundColor
                )

                EnhancedColorPicker(
                    label: "Secondary",
                    color: $customizer.secondaryColor,
                    description: "Supporting UI elements",
                    backgroundColor: customizer.backgroundColor
                )

                EnhancedColorPicker(
                    label: "Accent",
                    color: $customizer.accentColor,
                    description: "Highlights and notifications",
                    backgroundColor: customizer.backgroundColor
                )

                EnhancedColorPicker(
                    label: "Text Primary",
                    color: $customizer.textPrimaryColor,
                    description: "Main content text",
                    backgroundColor: customizer.backgroundColor,
                    isTextColor: true
                )

                EnhancedColorPicker(
                    label: "Text Secondary",
                    color: $customizer.textSecondaryColor,
                    description: "Supporting and secondary text",
                    backgroundColor: customizer.backgroundColor,
                    isTextColor: true
                )
            }

            // Enhanced Preset Themes with better visual hierarchy
            SectionHeader(title: "Preset Themes", icon: "wand.and.stars")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                EnhancedPresetTheme(
                    name: "Dark Pro",
                    colors: [Color(hex: 0x1a1a1a), Color(hex: 0x007AFF), Color(hex: 0x5E5CE6)],
                    description: "Professional dark theme",
                    customizer: customizer
                )
                EnhancedPresetTheme(
                    name: "Light Clean",
                    colors: [Color(hex: 0xF2F2F7), Color(hex: 0x007AFF), Color(hex: 0x34C759)],
                    description: "Clean and minimal",
                    customizer: customizer
                )
                EnhancedPresetTheme(
                    name: "Midnight",
                    colors: [Color(hex: 0x000000), Color(hex: 0xFF2D55), Color(hex: 0x64D2FF)],
                    description: "High contrast dark",
                    customizer: customizer
                )
                EnhancedPresetTheme(
                    name: "Nature",
                    colors: [Color(hex: 0x1B3A2F), Color(hex: 0x34C759), Color(hex: 0xA0845C)],
                    description: "Earthy green tones",
                    customizer: customizer
                )
            }
        }
    }

    var textCustomization: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionHeader(title: "Typography", icon: "textformat")

            // Font Scale with visual preview
            VStack(alignment: .leading, spacing: 8) {
                CustomSlider(
                    label: "Font Scale",
                    value: $customizer.fontScale,
                    range: 0.8...1.5,
                    step: 0.1
                )

                // Typography preview
                HStack(spacing: 20) {
                    Text("Aa")
                        .font(.system(size: 12 * customizer.fontScale))
                        .foregroundColor(.gray)
                    Text("Aa")
                        .font(.system(size: 16 * customizer.fontScale))
                        .foregroundColor(.white)
                    Text("Aa")
                        .font(.system(size: 24 * customizer.fontScale))
                        .foregroundColor(customizer.primaryColor)
                }
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.05))
                )
            }

            // Enhanced Font Weight Selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Font Weight")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)

                HStack(spacing: 8) {
                    FontWeightButton(weight: .light, label: "Light", selectedWeight: $customizer.fontWeight)
                    FontWeightButton(weight: .regular, label: "Regular", selectedWeight: $customizer.fontWeight)
                    FontWeightButton(weight: .medium, label: "Medium", selectedWeight: $customizer.fontWeight)
                    FontWeightButton(weight: .semibold, label: "Semibold", selectedWeight: $customizer.fontWeight)
                    FontWeightButton(weight: .bold, label: "Bold", selectedWeight: $customizer.fontWeight)
                }
            }

            // Font Selection with better UI
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Toggle("Use System Font", isOn: $customizer.useSystemFont)
                        .toggleStyle(EnhancedToggleStyle())

                    Spacer()

                    if customizer.useSystemFont {
                        Text("SF Pro Display")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                if !customizer.useSystemFont {
                    HStack(spacing: 8) {
                        Image(systemName: "textformat.alt")
                            .foregroundColor(.gray)

                        TextField("Custom Font Name", text: $customizer.customFontName)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(0.05))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                    }
                }
            }
        }
    }

    var effectsCustomization: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Visual Effects", icon: "sparkles")

            CustomSlider(
                label: "Glass Intensity",
                value: $customizer.glassIntensity,
                range: 0...1,
                step: 0.1
            )

            CustomSlider(
                label: "Glass Blur",
                value: $customizer.glassBlur,
                range: 0...50,
                step: 5
            )

            CustomSlider(
                label: "Animation Speed",
                value: $customizer.animationSpeed,
                range: 0.1...1.0,
                step: 0.1
            )
        }
    }

    var layoutCustomization: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Grid & Layout", icon: "square.grid.2x2")

            Stepper("Grid Columns: \(customizer.gridColumns)", value: $customizer.gridColumns, in: 1...6)

            CustomSlider(
                label: "Spacing",
                value: $customizer.spacing,
                range: 8...32,
                step: 4
            )
        }
    }

    var livePreviewArea: some View {
        ZStack {
            // Enhanced Background
            LinearGradient(
                colors: [
                    customizer.backgroundColor,
                    customizer.backgroundColor.opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Preview Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Live Preview")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(customizer.textPrimaryColor)

                        Text("Real-time theme preview")
                            .font(.system(size: 13))
                            .foregroundColor(customizer.textSecondaryColor)
                    }

                    Spacer()

                    // Visual indicators
                    HStack(spacing: 8) {
                        Circle()
                            .fill(customizer.primaryColor)
                            .frame(width: 12, height: 12)
                        Circle()
                            .fill(customizer.secondaryColor)
                            .frame(width: 12, height: 12)
                        Circle()
                            .fill(customizer.accentColor)
                            .frame(width: 12, height: 12)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.black.opacity(0.2))
                    )
                }
                .padding(20)
                .background(Color.black.opacity(0.2))

                // Preview Content
                ScrollView {
                    VStack(spacing: customizer.spacing * 1.5) {
                        // Sample Cards Grid
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: customizer.spacing), count: customizer.gridColumns),
                            spacing: customizer.spacing
                        ) {
                            ForEach(0..<9) { index in
                                SampleCard(customizer: customizer, index: index)
                            }
                        }
                        .padding()
                    }
                }
            }
        }
    }
}

// MARK: - Helper Components

// Tab Button with better visual feedback
struct TabButton: View {
    let title: String
    let icon: String
    let tag: Int
    @Binding var selection: Int

    var isSelected: Bool {
        selection == tag
    }

    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                selection = tag
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .symbolRenderingMode(.hierarchical)
                Text(title)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundColor(isSelected ? .white : .gray)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.blue.opacity(0.3) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.blue)
                .symbolRenderingMode(.hierarchical)
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
            Spacer()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
    }
}

struct CustomSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var unit: String = ""

    private var displayValue: String {
        if step >= 1 {
            return String(format: "%.0f", value) + unit
        } else {
            return String(format: "%.1f", value) + unit
        }
    }

    private var percentageComplete: Double {
        (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Label and Value with better typography
            HStack {
                Text(label)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))

                Spacer()

                // Value display with background
                Text(displayValue)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.blue.opacity(0.2))
                    )
            }

            // Enhanced slider with visual feedback
            ZStack(alignment: .leading) {
                // Track
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.1))
                    .frame(height: 6)

                // Progress
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [Color.blue.opacity(0.8), Color.blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: percentageComplete * 350, height: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: value)

                // Actual slider (invisible, for interaction)
                Slider(value: $value, in: range, step: step)
                    .opacity(0.01)
            }
            .frame(height: 20)
        }
        .padding(.vertical, 4)
    }
}

struct SampleCard: View {
    @ObservedObject var customizer: ThemeCustomizer
    let index: Int

    // Sample data for variety
    private var sampleData: (icon: String, title: String, subtitle: String, status: String, statusColor: Color) {
        let samples = [
            ("folder.fill", "GitHub Manager", "Enterprise repository", "Active", Color.green),
            ("doc.text.fill", "Documentation", "Updated 2 hours ago", "Ready", Color.blue),
            ("shield.checkered", "Security Module", "Advanced protection", "Secured", customizer.accentColor),
            ("chart.bar.fill", "Analytics", "Real-time insights", "Running", Color.orange),
            ("person.2.fill", "Team Workspace", "5 collaborators", "Shared", Color.purple),
            ("bolt.fill", "Performance", "Optimized build", "Fast", Color.yellow),
            ("cloud.fill", "Cloud Sync", "Auto-backup enabled", "Synced", Color.cyan),
            ("star.fill", "Featured Project", "Top rated", "Popular", Color.pink),
            ("gear", "Settings", "Customization options", "Configure", Color.gray)
        ]
        return samples[index % samples.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header with icon and title
            HStack {
                Image(systemName: sampleData.icon)
                    .font(.system(size: 18 * customizer.fontScale))
                    .foregroundColor(customizer.primaryColor)
                    .symbolRenderingMode(.hierarchical)

                VStack(alignment: .leading, spacing: 2) {
                    Text(sampleData.title)
                        .font(.system(size: 14 * customizer.fontScale, weight: customizer.fontWeight))
                        .foregroundColor(customizer.textPrimaryColor)

                    Text(sampleData.subtitle)
                        .font(.system(size: 11 * customizer.fontScale))
                        .foregroundColor(customizer.textSecondaryColor)
                        .lineLimit(1)
                }
                Spacer()
            }

            // Status indicator
            HStack {
                Circle()
                    .fill(sampleData.statusColor)
                    .frame(width: 6, height: 6)

                Text(sampleData.status)
                    .font(.system(size: 11 * customizer.fontScale, weight: .medium))
                    .foregroundColor(sampleData.statusColor)

                Spacer()

                // Action button
                Image(systemName: "arrow.right.circle")
                    .font(.system(size: 16))
                    .foregroundColor(customizer.primaryColor.opacity(0.7))
            }
        }
        .padding(14)
        .background(
            Group {
                if customizer.enableBlurEffect {
                    // Glass morphism effect
                    RoundedRectangle(cornerRadius: customizer.cardCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(customizer.cardTransparency * 0.8),
                                    Color.white.opacity(customizer.cardTransparency)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: customizer.cardCornerRadius)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            customizer.primaryColor.opacity(0.4),
                                            customizer.primaryColor.opacity(0.2)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: customizer.cardBorderWidth
                                )
                        )
                } else {
                    // Standard card
                    RoundedRectangle(cornerRadius: customizer.cardCornerRadius)
                        .fill(Color.white.opacity(customizer.cardOpacity * 0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: customizer.cardCornerRadius)
                                .stroke(customizer.primaryColor.opacity(0.3), lineWidth: customizer.cardBorderWidth)
                        )
                }
            }
        )
        .shadow(
            color: customizer.shadowColor.opacity(customizer.shadowOpacity),
            radius: customizer.shadowRadius
        )
    }
}

struct PresetThemeButton: View {
    let name: String
    let colors: [Color]

    var body: some View {
        Button {
            // Apply preset
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 2) {
                    ForEach(colors, id: \.self) { color in
                        Circle()
                            .fill(color)
                            .frame(width: 16, height: 16)
                    }
                }
                Text(name)
                    .font(.caption)
            }
            .padding(8)
            .background(Color.white.opacity(0.1))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

// Export/Import Sheets
struct ExportThemeSheet: View {
    let themeJSON: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Export Theme")
                .font(.headline)

            TextEditor(text: .constant(themeJSON))
                .font(.system(.body, design: .monospaced))
                .frame(height: 300)

            HStack {
                Button("Copy to Clipboard") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(themeJSON, forType: .string)
                }

                Button("Done") {
                    dismiss()
                }
            }
        }
        .padding()
        .frame(width: 500)
    }
}

struct ImportThemeSheet: View {
    let onImport: (String) -> Void
    @State private var importText = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Import Theme")
                .font(.headline)

            TextEditor(text: $importText)
                .font(.system(.body, design: .monospaced))
                .frame(height: 300)

            HStack {
                Button("Cancel") {
                    dismiss()
                }

                Button("Import") {
                    onImport(importText)
                    dismiss()
                }
                .buttonStyle(NNGPrimaryButton())
            }
        }
        .padding()
        .frame(width: 500)
    }
}

// MARK: - Enhanced UI Components for NN/g Design

struct EnhancedColorPicker: View {
    let label: String
    @Binding var color: Color
    let description: String
    var backgroundColor: Color = Color(red: 0.11, green: 0.11, blue: 0.14)
    var isTextColor: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            // Color preview circle with border
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 36, height: 36)
                Circle()
                    .stroke(Color.white.opacity(0.3), lineWidth: 2)
                    .frame(width: 36, height: 36)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(label)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)

                    // WCAG compliance indicator for text colors
                    if isTextColor {
                        ContrastIndicator(
                            foregroundColor: color,
                            backgroundColor: backgroundColor
                        )
                    }
                }

                Text(description)
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }

            Spacer()

            ColorPicker("", selection: $color)
                .labelsHidden()
                .frame(width: 40)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(description)")
        .accessibilityHint("Activate to change color")
    }
}

struct ContrastIndicator: View {
    let foregroundColor: Color
    let backgroundColor: Color

    var contrastRatio: Double {
        foregroundColor.contrastRatio(with: backgroundColor)
    }

    var meetsAA: Bool {
        foregroundColor.meetsWCAGLevel(with: backgroundColor, level: .AA)
    }

    var meetsAAA: Bool {
        foregroundColor.meetsWCAGLevel(with: backgroundColor, level: .AAA)
    }

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: meetsAA ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 10))
                .foregroundColor(meetsAA ? .green : .red)

            Text(String(format: "%.1f:1", contrastRatio))
                .font(.system(size: 9))
                .foregroundColor(meetsAA ? .green : .orange)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.black.opacity(0.3))
        )
        .help("WCAG Contrast Ratio: \(String(format: "%.1f", contrastRatio)):1 - \(meetsAAA ? "AAA" : meetsAA ? "AA" : "Fails")")
    }
}

struct EnhancedPresetTheme: View {
    let name: String
    let colors: [Color]
    let description: String
    @ObservedObject var customizer: ThemeCustomizer

    @State private var isHovered = false

    var body: some View {
        Button {
            applyTheme()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                // Color preview dots
                HStack(spacing: 4) {
                    ForEach(colors, id: \.self) { color in
                        Circle()
                            .fill(color)
                            .frame(width: 20, height: 20)
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)

                    Text(description)
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isHovered ? Color.white.opacity(0.1) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isHovered ? colors[1].opacity(0.5) : Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }

    private func applyTheme() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            if colors.count >= 3 {
                customizer.backgroundColor = colors[0]
                customizer.primaryColor = colors[1]
                customizer.accentColor = colors[2]
            }
        }
    }
}

// Color extension for hex initialization and contrast checking
extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }

    // WCAG contrast ratio calculation
    func contrastRatio(with otherColor: Color) -> Double {
        let l1 = self.luminance()
        let l2 = otherColor.luminance()
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    func luminance() -> Double {
        let components = NSColor(self).cgColor.components ?? [0, 0, 0, 1]
        let red = components[0]
        let green = components[1]
        let blue = components[2]

        func adjustGamma(_ component: CGFloat) -> CGFloat {
            if component <= 0.03928 {
                return component / 12.92
            } else {
                return pow((component + 0.055) / 1.055, 2.4)
            }
        }

        let r = adjustGamma(red)
        let g = adjustGamma(green)
        let b = adjustGamma(blue)

        return 0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)
    }

    // WCAG compliance levels
    func meetsWCAGLevel(with backgroundColor: Color, level: WCAGLevel = .AA, isLargeText: Bool = false) -> Bool {
        let ratio = contrastRatio(with: backgroundColor)

        switch level {
        case .AA:
            return isLargeText ? ratio >= 3.0 : ratio >= 4.5
        case .AAA:
            return isLargeText ? ratio >= 4.5 : ratio >= 7.0
        }
    }
}

enum WCAGLevel {
    case AA
    case AAA
}

// MARK: - Typography Components

struct FontWeightButton: View {
    let weight: Font.Weight
    let label: String
    @Binding var selectedWeight: Font.Weight

    var isSelected: Bool { selectedWeight == weight }
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        Button {
            if reduceMotion {
                selectedWeight = weight
            } else {
                withAnimation(.easeInOut(duration: 0.2)) {
                    selectedWeight = weight
                }
            }
        } label: {
            Text(label)
                .font(.system(size: 12, weight: weight))
                .foregroundColor(isSelected ? .white : .gray)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? Color.blue.opacity(0.3) : Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(isSelected ? Color.blue.opacity(0.5) : Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) font weight")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint("Double tap to select this font weight")
    }
}

struct EnhancedToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label

            Spacer()

            RoundedRectangle(cornerRadius: 16)
                .fill(configuration.isOn ? Color.blue : Color.white.opacity(0.1))
                .frame(width: 48, height: 28)
                .overlay(
                    Circle()
                        .fill(Color.white)
                        .frame(width: 22, height: 22)
                        .offset(x: configuration.isOn ? 10 : -10)
                )
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        configuration.isOn.toggle()
                    }
                }
        }
    }
}
