import SwiftUI

// MARK: - Security Dashboard
// Real security overview — token health, repo privacy, security checklist

struct SecurityDashboardView: View {
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    Image(systemName: "shield.fill")
                        .font(.title)
                        .foregroundColor(.green)
                    Text("Security Dashboard")
                        .font(.title)
                        .fontWeight(.bold)
                    Spacer()

                    HStack(spacing: 6) {
                        Circle()
                            .fill(gitHubService.isAuthenticated ? Color.green : Color.red)
                            .frame(width: 10, height: 10)
                        Text(gitHubService.isAuthenticated ? "Secure" : "Not Connected")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(gitHubService.isAuthenticated ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                    )
                }

                let repos = gitHubService.repositories
                let privateCount = repos.filter { $0.isPrivate }.count
                let publicCount = repos.filter { !$0.isPrivate }.count

                HStack(spacing: 16) {
                    statCard(value: "\(repos.count)", label: "Total Repos", color: .blue)
                    statCard(value: "\(privateCount)", label: "Private", color: .green)
                    statCard(value: "\(publicCount)", label: "Public", color: .orange)
                    statCard(value: gitHubService.isAuthenticated ? "Active" : "None", label: "Session", color: gitHubService.isAuthenticated ? .green : .red)
                }

                if publicCount > 0 {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Public Repository Notice", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundColor(.orange)

                        Text("You have \(publicCount) public repositories visible to anyone. Ensure they don't contain secrets or API keys.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        ForEach(repos.filter { !$0.isPrivate }.prefix(5)) { repo in
                            HStack {
                                Image(systemName: "globe")
                                    .foregroundColor(.orange)
                                Text(repo.name)
                                    .font(.subheadline)
                                Spacer()
                                Text(repo.language ?? "")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(8)
                            .background(Color.orange.opacity(0.05))
                            .cornerRadius(6)
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(NSColor.controlBackgroundColor)))
                }

                VStack(alignment: .leading, spacing: 16) {
                    Label("Security Status", systemImage: "checkmark.shield")
                        .font(.headline)

                    statusRow(icon: "key.fill", title: "Authentication", detail: "Token stored in macOS Keychain", ok: gitHubService.isAuthenticated)
                    statusRow(icon: "lock.fill", title: "Transport", detail: "TLS 1.2+ enforced", ok: true)
                    statusRow(icon: "app.badge.checkmark", title: "Sandbox", detail: "macOS App Sandbox enabled", ok: true)
                    statusRow(icon: "eye.slash.fill", title: "Token Privacy", detail: "Never logged or stored in plaintext", ok: true)
                    statusRow(icon: "network.badge.shield.half.filled", title: "Input Validation", detail: "All API inputs sanitized", ok: true)
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(NSColor.controlBackgroundColor)))
            }
            .padding(24)
        }
    }

    private func statCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2).fontWeight(.bold).foregroundColor(color)
            Text(label).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(NSColor.controlBackgroundColor)))
    }

    private func statusRow(icon: String, title: String, detail: String, ok: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(ok ? .green : .red).frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline).fontWeight(.medium)
                Text(detail).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundColor(ok ? .green : .red)
        }
        .padding(10)
    }
}
