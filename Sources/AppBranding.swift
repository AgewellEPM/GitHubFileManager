import SwiftUI
import AppKit

/// App branding and icon management
struct AppBranding {

    /// The official app icon - folder with gear badge
    static let iconName = "folder.badge.gearshape"

    /// Brand colors
    static let primaryColor = Color(red: 0.2, green: 0.4, blue: 1.0) // GitHub blue
    static let accentColor = Color(red: 0.0, green: 0.8, blue: 0.4) // Success green

    /// Create the app icon as an NSImage for menu bar
    static func createMenuBarIcon() -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        return NSImage(systemSymbolName: iconName, accessibilityDescription: "GitHub File Manager")?
            .withSymbolConfiguration(config)
    }

    /// Create a large app icon for display
    static func createAppIcon(size: CGFloat = 512) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: size * 0.6, weight: .regular)
        let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "GitHub File Manager")?
            .withSymbolConfiguration(config)

        // Create a new image with proper size
        let finalImage = NSImage(size: NSSize(width: size, height: size))
        finalImage.lockFocus()

        // Draw gradient background
        let gradient = NSGradient(colors: [
            NSColor(red: 0.1, green: 0.15, blue: 0.2, alpha: 1.0),
            NSColor(red: 0.15, green: 0.25, blue: 0.35, alpha: 1.0)
        ])
        let rect = NSRect(x: 0, y: 0, width: size, height: size)
        gradient?.draw(in: rect, angle: 135)

        // Draw the icon symbol
        if let icon = image {
            let iconSize = size * 0.7
            let iconRect = NSRect(
                x: (size - iconSize) / 2,
                y: (size - iconSize) / 2,
                width: iconSize,
                height: iconSize
            )

            // Tint the icon with brand color
            NSColor(red: 0.2, green: 0.4, blue: 1.0, alpha: 1.0).set()
            icon.draw(in: iconRect)
        }

        finalImage.unlockFocus()
        return finalImage
    }

    /// Save app icon to desktop for preview
    static func saveIconPreview() -> URL? {
        guard let icon = createAppIcon() else { return nil }
        guard let tiffData = icon.tiffRepresentation else { return nil }
        guard let bitmapImage = NSBitmapImageRep(data: tiffData) else { return nil }
        guard let pngData = bitmapImage.representation(using: .png, properties: [:]) else { return nil }

        let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first!
        let fileURL = desktopURL.appendingPathComponent("GitHubFileManager_Icon.png")

        try? pngData.write(to: fileURL)
        return fileURL
    }
}

/// Preview view to show the branded icon
struct AppIconPreview: View {
    @State private var savedPath: String?

    var body: some View {
        VStack(spacing: 30) {
            // Large icon display
            VStack(spacing: 20) {
                Text("GitHub File Manager")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(AppBranding.primaryColor)

                // Icon representation using SwiftUI
                ZStack {
                    // Background gradient
                    LinearGradient(
                        colors: [
                            Color(red: 0.1, green: 0.15, blue: 0.2),
                            Color(red: 0.15, green: 0.25, blue: 0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: 200, height: 200)
                    .cornerRadius(40)
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)

                    // Icon
                    Image(systemName: AppBranding.iconName)
                        .font(.system(size: 100, weight: .regular))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    AppBranding.primaryColor,
                                    AppBranding.primaryColor.opacity(0.8)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }

                Text("Your GitHub Library System")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
            }

            // Menu bar preview
            VStack(spacing: 10) {
                Text("Menu Bar Appearance")
                    .font(.headline)

                HStack(spacing: 8) {
                    Image(systemName: AppBranding.iconName)
                        .font(.system(size: 14))
                        .foregroundColor(.primary)

                    Text("GitHub File Manager")
                        .font(.system(size: 13))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(6)
            }

            // Save button
            Button {
                if let url = AppBranding.saveIconPreview() {
                    savedPath = url.path
                }
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.down")
                    Text("Save Icon to Desktop")
                }
            }
            .buttonStyle(.borderedProminent)

            if let path = savedPath {
                Text("Saved to: \(path)")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding(40)
        .frame(width: 500, height: 600)
    }
}

#Preview {
    AppIconPreview()
}