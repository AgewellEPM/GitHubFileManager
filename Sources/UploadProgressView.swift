import SwiftUI

// MARK: - Upload Progress View
struct UploadProgressView: View {
    @ObservedObject var uploader = AutoProjectUploader.shared
    @State private var showDetails = false

    var body: some View {
        if !uploader.activeUploads.isEmpty || !uploader.recentCompletions.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                Button(action: { withAnimation(.spring()) { showDetails.toggle() } }) {
                    HStack {
                        PulsingView(color: .blue, size: 12)

                        Text("Uploads")
                            .font(.headline)
                            .foregroundColor(.primary)

                        Spacer()

                        if !uploader.activeUploads.isEmpty {
                            Text("\(uploader.activeUploads.count)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(Color.blue)
                                        .glow(color: .blue, radius: 5)
                                )
                        }

                        Image(systemName: showDetails ? "chevron.up" : "chevron.down")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .springScale(isActive: showDetails)

                if showDetails {
                    VStack(spacing: 12) {
                        // Active uploads
                        ForEach(uploader.activeUploads) { upload in
                            UploadCard(upload: upload)
                                .transition(.asymmetric(
                                    insertion: .scale.combined(with: .opacity),
                                    removal: .scale.combined(with: .opacity)
                                ))
                        }

                        // Recent completions
                        ForEach(uploader.recentCompletions) { completion in
                            CompletionCard(completion: completion)
                                .transition(.asymmetric(
                                    insertion: .scale.combined(with: .opacity),
                                    removal: .scale.combined(with: .opacity)
                                ))
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .background(GlassmorphicBackground(color: .blue))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
            .padding()
        }
    }
}

// MARK: - Upload Card
struct UploadCard: View {
    let upload: UploadProgress
    @State private var animate = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title3)
                    .foregroundColor(.blue)
                    .rotationEffect(.degrees(animate ? 360 : 0))

                VStack(alignment: .leading, spacing: 2) {
                    Text(upload.projectName)
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Text(upload.phase.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text("\(Int(upload.progress * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.blue.opacity(0.2))

                    // Progress fill
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * upload.progress)
                        .glow(color: .blue, radius: 3)

                    // Shimmer effect
                    if upload.progress < 1.0 {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [.clear, .white.opacity(0.5), .clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * 0.3)
                            .offset(x: animate ? geometry.size.width : -geometry.size.width * 0.3)
                    }
                }
            }
            .frame(height: 8)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .onAppear {
            withAnimation(
                Animation.linear(duration: 1.5)
                    .repeatForever(autoreverses: false)
            ) {
                animate = true
            }
        }
    }
}

// MARK: - Completion Card
struct CompletionCard: View {
    let completion: UploadCompletion
    @State private var showDetails = false

    var body: some View {
        HStack {
            Image(systemName: completion.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.title3)
                .foregroundColor(completion.success ? .green : .red)
                .glow(color: completion.success ? .green : .red, radius: 5)

            VStack(alignment: .leading, spacing: 2) {
                Text(completion.projectName)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(completion.success ? "Uploaded successfully" : "Upload failed")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(timeAgo(completion.timestamp))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .springScale(isActive: showDetails)
    }

    private func timeAgo(_ date: Date) -> String {
        let seconds = Date().timeIntervalSince(date)
        if seconds < 60 {
            return "just now"
        } else if seconds < 3600 {
            let minutes = Int(seconds / 60)
            return "\(minutes)m ago"
        } else {
            let hours = Int(seconds / 3600)
            return "\(hours)h ago"
        }
    }
}

// MARK: - Floating Upload Widget
struct FloatingUploadWidget: View {
    var body: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                UploadProgressView()
                    .frame(maxWidth: 400)
            }
        }
        .padding()
    }
}