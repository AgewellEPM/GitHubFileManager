import SwiftUI

// File transfer animation overlay
struct FileTransferAnimation: View {
    let isCheckingOut: Bool
    let fileName: String
    @Binding var isAnimating: Bool

    @State private var offset = CGSize.zero
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0

    private var startPoint: CGPoint {
        isCheckingOut ? CGPoint(x: 400, y: 300) : CGPoint(x: 800, y: 100)
    }

    private var endPoint: CGPoint {
        isCheckingOut ? CGPoint(x: 800, y: 100) : CGPoint(x: 400, y: 300)
    }

    var body: some View {
        ZStack {
            if isAnimating {
                // Dark overlay
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.3), value: isAnimating)

                // Animated file icon
                VStack(spacing: 12) {
                    ZStack {
                        // File icon background
                        RoundedRectangle(cornerRadius: 12)
                            .fill(LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.blue.opacity(0.8),
                                    Color.blue.opacity(0.6)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 80, height: 100)
                            .shadow(color: .blue.opacity(0.5), radius: 20, x: 0, y: 10)

                        // File icon
                        Image(systemName: "doc.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.white)
                    }
                    .rotationEffect(.degrees(rotation))

                    // File name
                    Text(fileName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.8))
                        )

                    // Transfer direction indicator
                    HStack(spacing: 8) {
                        if isCheckingOut {
                            Image(systemName: "cloud.fill")
                                .foregroundColor(.white)
                            Image(systemName: "arrow.right")
                                .foregroundColor(.white)
                            Image(systemName: "desktopcomputer")
                                .foregroundColor(.white)
                        } else {
                            Image(systemName: "desktopcomputer")
                                .foregroundColor(.white)
                            Image(systemName: "arrow.right")
                                .foregroundColor(.white)
                            Image(systemName: "cloud.fill")
                                .foregroundColor(.white)
                        }
                    }
                    .font(.title3)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.blue.opacity(0.8))
                    )
                }
                .scaleEffect(scale)
                .opacity(opacity)
                .offset(offset)
                .onAppear {
                    animateTransfer()
                }
            }
        }
    }

    private func animateTransfer() {
        // Initial position
        offset = CGSize(
            width: startPoint.x - 400,
            height: startPoint.y - 300
        )

        // Animate to end position
        withAnimation(.easeInOut(duration: 1.5)) {
            offset = CGSize(
                width: endPoint.x - 400,
                height: endPoint.y - 300
            )
        }

        // Scale animation
        withAnimation(.easeInOut(duration: 0.3)) {
            scale = 1.2
        }

        withAnimation(.easeInOut(duration: 0.3).delay(0.3)) {
            scale = 0.8
        }

        withAnimation(.easeInOut(duration: 0.3).delay(1.2)) {
            scale = 1.5
        }

        // Rotation animation
        withAnimation(.linear(duration: 1.5)) {
            rotation = 360
        }

        // Fade out
        withAnimation(.easeIn(duration: 0.3).delay(1.5)) {
            opacity = 0
        }

        // Complete animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            isAnimating = false
        }
    }
}

// Multiple files transfer animation
struct MultiFileTransferAnimation: View {
    let isCheckingOut: Bool
    let fileCount: Int
    @Binding var isAnimating: Bool

    @State private var fileAnimations: [Bool] = []
    @State private var currentFileIndex = 0

    var body: some View {
        ZStack {
            if isAnimating {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()

                VStack(spacing: 30) {
                    // Progress indicator
                    VStack(spacing: 12) {
                        Text(isCheckingOut ? "Checking Out Project" : "Checking In Changes")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)

                        Text("\(currentFileIndex + 1) of \(fileCount) files")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.8))

                        ProgressView(value: Double(currentFileIndex + 1), total: Double(fileCount))
                            .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                            .frame(width: 300)
                            .scaleEffect(1.5)
                    }
                    .padding(30)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.black.opacity(0.8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.blue.opacity(0.5), lineWidth: 2)
                            )
                    )

                    // Animated files grid
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(60)), count: min(fileCount, 8)), spacing: 20) {
                        ForEach(0..<min(fileCount, 24), id: \.self) { index in
                            FileIcon(
                                isAnimating: index < fileAnimations.count ? fileAnimations[index] : false,
                                isCheckingOut: isCheckingOut,
                                delay: Double(index) * 0.1
                            )
                        }
                    }
                    .frame(maxWidth: 500)
                }
                .onAppear {
                    animateFiles()
                }
            }
        }
    }

    private func animateFiles() {
        fileAnimations = Array(repeating: false, count: min(fileCount, 24))

        for i in 0..<fileAnimations.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.1) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                    if i < fileAnimations.count {
                        fileAnimations[i] = true
                        currentFileIndex = i
                    }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + Double(fileCount) * 0.1 + 1.0) {
            withAnimation(.easeOut(duration: 0.3)) {
                isAnimating = false
            }
        }
    }
}

struct FileIcon: View {
    let isAnimating: Bool
    let isCheckingOut: Bool
    let delay: Double

    @State private var offset: CGFloat = 0
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 0

    var body: some View {
        Image(systemName: isAnimating ? "doc.fill" : "doc")
            .font(.title2)
            .foregroundColor(isAnimating ? .blue : .gray)
            .scaleEffect(scale)
            .rotationEffect(.degrees(rotation))
            .offset(y: offset)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(delay)) {
                    scale = 1.0
                }

                if isAnimating {
                    withAnimation(.easeInOut(duration: 0.5).delay(delay)) {
                        offset = isCheckingOut ? -30 : 30
                    }
                    withAnimation(.easeInOut(duration: 0.5).delay(delay + 0.5)) {
                        offset = 0
                    }
                    withAnimation(.linear(duration: 1.0).delay(delay)) {
                        rotation = 360
                    }
                }
            }
    }
}

// Desktop visual representation
struct DesktopVisualization: View {
    let isReceivingFiles: Bool
    @State private var pulse: CGFloat = 1.0

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.blue.opacity(0.3), lineWidth: 2)
                    .frame(width: 200, height: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.5))
                    )

                VStack(spacing: 12) {
                    Image(systemName: "desktopcomputer")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                        .scaleEffect(pulse)

                    Text("Local Desktop")
                        .font(.caption)
                        .foregroundColor(.white)

                    if isReceivingFiles {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down.circle.fill")
                                .foregroundColor(.green)
                            Text("Receiving...")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }
                }
            }
            .scaleEffect(isReceivingFiles ? 1.1 : 1.0)
            .animation(.easeInOut(duration: 0.3), value: isReceivingFiles)
        }
        .onAppear {
            if isReceivingFiles {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    pulse = 1.2
                }
            }
        }
    }
}

// GitHub cloud visual representation
struct GitHubCloudVisualization: View {
    let isSendingFiles: Bool
    @State private var cloudOffset: CGFloat = 0

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.green.opacity(0.3), lineWidth: 2)
                    .frame(width: 200, height: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.5))
                    )

                VStack(spacing: 12) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.green)
                        .offset(y: cloudOffset)

                    Text("GitHub Repository")
                        .font(.caption)
                        .foregroundColor(.white)

                    if isSendingFiles {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.circle.fill")
                                .foregroundColor(.blue)
                            Text("Uploading...")
                                .font(.caption2)
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .scaleEffect(isSendingFiles ? 1.1 : 1.0)
            .animation(.easeInOut(duration: 0.3), value: isSendingFiles)
        }
        .onAppear {
            if isSendingFiles {
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    cloudOffset = -5
                }
            }
        }
    }
}