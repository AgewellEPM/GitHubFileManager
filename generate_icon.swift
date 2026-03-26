#!/usr/bin/env swift

import Foundation
import AppKit

// Quick script to generate app icon
print("🎨 Generating GitHub File Manager App Icon...")

// Run the icon generator
let task = Process()
task.launchPath = "/usr/bin/swift"
task.arguments = [
    "-e",
    """
    import AppKit

    let size: CGFloat = 1024
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    // Purple gradient background
    let gradient = NSGradient(colors: [
        NSColor(red: 0.45, green: 0.35, blue: 0.65, alpha: 1.0),
        NSColor(red: 0.6, green: 0.4, blue: 0.8, alpha: 1.0)
    ])!

    let rect = NSRect(origin: .zero, size: NSSize(width: size, height: size))
    let path = NSBezierPath(roundedRect: rect, xRadius: size * 0.22, yRadius: size * 0.22)
    path.addClip()
    gradient.draw(in: rect, angle: 135)

    image.unlockFocus()

    // Save
    if let tiff = image.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiff),
       let png = bitmap.representation(using: .png, properties: [:]) {
        let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
        try? png.write(to: desktop.appendingPathComponent("AppIcon.png"))
        print("✅ Icon saved to Desktop/AppIcon.png")
    }
    """
]

task.launch()
task.waitUntilExit()