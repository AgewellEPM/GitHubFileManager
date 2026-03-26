import SwiftUI
import AppKit

/// Generates custom app icons in GitHub style
struct AppIconGenerator {

    /// Generate all required app icon sizes
    static func generateIconSet() {
        let sizes: [CGFloat] = [16, 32, 64, 128, 256, 512, 1024]

        let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first!
        let iconSetPath = desktopURL.appendingPathComponent("AppIcon.iconset")

        // Create iconset directory
        try? FileManager.default.createDirectory(at: iconSetPath, withIntermediateDirectories: true)

        for size in sizes {
            // Generate 1x
            if let icon = generateIcon(size: size) {
                saveIcon(icon, at: iconSetPath, size: Int(size), scale: 1)
            }

            // Generate 2x (retina)
            if let icon = generateIcon(size: size * 2) {
                saveIcon(icon, at: iconSetPath, size: Int(size), scale: 2)
            }
        }

        // DEBUG: print("✅ Icon set generated at: \(iconSetPath.path)")
        // DEBUG: print("Run: iconutil -c icns \(iconSetPath.path)")
    }

    /// Generate a single icon at specified size
    static func generateIcon(size: CGFloat) -> NSImage? {
        let image = NSImage(size: NSSize(width: size, height: size))

        image.lockFocus()

        // Background - Purple gradient
        let gradient = NSGradient(colors: [
            NSColor(red: 0.45, green: 0.35, blue: 0.65, alpha: 1.0), // Darker purple
            NSColor(red: 0.6, green: 0.4, blue: 0.8, alpha: 1.0)    // Lighter purple
        ])

        let rect = NSRect(origin: .zero, size: NSSize(width: size, height: size))
        let cornerRadius = size * 0.22 // Rounded corners like macOS icons

        let path = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
        path.addClip()

        gradient?.draw(in: rect, angle: 135)

        // Draw folder icon with gear
        let iconSize = size * 0.5
        let iconRect = NSRect(
            x: (size - iconSize) / 2,
            y: (size - iconSize) / 2 + size * 0.05, // Slightly up
            width: iconSize,
            height: iconSize
        )

        // Create folder path
        let folderPath = NSBezierPath()
        let folderWidth = iconSize
        let folderHeight = iconSize * 0.75
        let tabWidth = folderWidth * 0.3
        let tabHeight = folderHeight * 0.2

        let folderX = iconRect.minX
        let folderY = iconRect.minY

        // Folder body
        folderPath.move(to: NSPoint(x: folderX, y: folderY))
        folderPath.line(to: NSPoint(x: folderX, y: folderY + folderHeight))
        folderPath.line(to: NSPoint(x: folderX + folderWidth, y: folderY + folderHeight))
        folderPath.line(to: NSPoint(x: folderX + folderWidth, y: folderY))

        // Folder tab
        folderPath.line(to: NSPoint(x: folderX + tabWidth + tabHeight, y: folderY))
        folderPath.line(to: NSPoint(x: folderX + tabWidth, y: folderY - tabHeight))
        folderPath.line(to: NSPoint(x: folderX, y: folderY - tabHeight))
        folderPath.close()

        // Fill folder with lighter color
        NSColor(red: 0.7, green: 0.6, blue: 0.9, alpha: 1.0).setFill()
        folderPath.fill()

        // Folder outline
        NSColor.white.withAlphaComponent(0.8).setStroke()
        folderPath.lineWidth = size * 0.008
        folderPath.stroke()

        // Draw gear badge
        let gearSize = iconSize * 0.35
        let gearX = folderX + folderWidth - gearSize * 0.7
        let gearY = folderY + folderHeight - gearSize * 0.7

        drawGear(at: NSPoint(x: gearX, y: gearY), size: gearSize)

        // Add subtle shadow
        let shadowPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
        NSColor.black.withAlphaComponent(0.2).setStroke()
        shadowPath.lineWidth = size * 0.01
        shadowPath.stroke()

        image.unlockFocus()

        return image
    }

    /// Draw a gear/settings icon
    private static func drawGear(at center: NSPoint, size: CGFloat) {
        let gearPath = NSBezierPath()
        let radius = size / 2
        let innerRadius = radius * 0.4
        let toothCount = 8
        let toothHeight = radius * 0.2

        for i in 0..<toothCount * 2 {
            let angle = CGFloat(i) * .pi / CGFloat(toothCount)
            let r = (i % 2 == 0) ? radius : (radius - toothHeight)
            let x = center.x + r * cos(angle)
            let y = center.y + r * sin(angle)

            if i == 0 {
                gearPath.move(to: NSPoint(x: x, y: y))
            } else {
                gearPath.line(to: NSPoint(x: x, y: y))
            }
        }
        gearPath.close()

        // Fill gear
        NSColor(red: 0.3, green: 0.25, blue: 0.5, alpha: 1.0).setFill()
        gearPath.fill()

        // Inner circle (hole)
        let innerCircle = NSBezierPath()
        innerCircle.appendArc(
            withCenter: center,
            radius: innerRadius,
            startAngle: 0,
            endAngle: 360
        )

        NSColor(red: 0.7, green: 0.6, blue: 0.9, alpha: 1.0).setFill()
        innerCircle.fill()

        // Gear outline
        NSColor.white.withAlphaComponent(0.9).setStroke()
        gearPath.lineWidth = size * 0.03
        gearPath.stroke()
    }

    /// Save icon to file
    private static func saveIcon(_ image: NSImage, at directory: URL, size: Int, scale: Int) {
        guard let tiffData = image.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
            return
        }

        let filename: String
        if scale == 1 {
            filename = "icon_\(size)x\(size).png"
        } else {
            filename = "icon_\(size)x\(size)@\(scale)x.png"
        }

        let fileURL = directory.appendingPathComponent(filename)
        try? pngData.write(to: fileURL)
        // DEBUG: print("Generated: \(filename)")
    }
}

/// SwiftUI view to trigger icon generation
struct IconGeneratorView: View {
    @State private var generated = false

    var body: some View {
        VStack(spacing: 30) {
            Text("App Icon Generator")
                .font(.title)
                .fontWeight(.bold)

            // Preview
            Image(nsImage: AppIconGenerator.generateIcon(size: 256) ?? NSImage())
                .frame(width: 256, height: 256)
                .cornerRadius(56)
                .shadow(radius: 20)

            Button("Generate Icon Set") {
                AppIconGenerator.generateIconSet()
                generated = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            if generated {
                VStack(spacing: 10) {
                    Text("✅ Icon set generated!")
                        .foregroundColor(.green)
                        .fontWeight(.semibold)

                    Text("Check your Desktop for AppIcon.iconset")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("Run: iconutil -c icns ~/Desktop/AppIcon.iconset")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textSelection(.enabled)
                }
            }
        }
        .padding(40)
        .frame(width: 400, height: 500)
    }
}