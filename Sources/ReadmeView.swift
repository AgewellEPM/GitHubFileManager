import SwiftUI
import AppKit

// README display following NN/g content presentation principles
struct ReadmeView: View {
    let repository: Repository
    @State private var readmeContent: String = ""
    @State private var isLoading = true
    @State private var loadError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with README icon and title
            HStack(spacing: NNGDesignSystem.spacing.md) {
                Image(systemName: "doc.text")
                    .font(.title2)
                    .foregroundColor(NNGDesignSystem.colors.primary)

                Text("README")
                    .font(NNGDesignSystem.typography.h2)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Spacer()

                // Copy button
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(readmeContent, forType: .string)
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "doc.on.doc")
                        Text("Copy")
                    }
                    .font(NNGDesignSystem.typography.bodySmall)
                }
                .buttonStyle(NNGSecondaryButton())
                .disabled(readmeContent.isEmpty)
            }
            .padding(NNGDesignSystem.spacing.lg)
            .background(.ultraThinMaterial)

            Divider()
                .background(NNGDesignSystem.colors.border)

            // Content area
            ScrollView {
                if isLoading {
                    VStack(spacing: NNGDesignSystem.spacing.lg) {
                        ProgressView()
                            .scaleEffect(1.5)

                        Text("Loading README...")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NNGDesignSystem.spacing.xxl)
                } else if let error = loadError {
                    // Error state with helpful message
                    VStack(spacing: NNGDesignSystem.spacing.lg) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(NNGDesignSystem.colors.warning)

                        Text("README Not Available")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Text(error)
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 400)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NNGDesignSystem.spacing.xxl)
                } else {
                    // README content with professional typography
                    VStack(alignment: .leading, spacing: 0) {
                        Text(readmeContent)
                            .font(.system(size: 14, design: .default))
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(NNGDesignSystem.spacing.xl)
                    }
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                .fill(NNGDesignSystem.colors.backgroundSecondary.opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                        .stroke(NNGDesignSystem.colors.border.opacity(0.3), lineWidth: 1)
                )
        )
        .onAppear {
            fetchReadme()
        }
    }

    private func fetchReadme() {
        isLoading = true
        loadError = nil

        guard let service = GitHubServiceManager.shared,
              let token = service.accessToken else {
            loadError = "Not authenticated with GitHub"
            isLoading = false
            return
        }

        // Try common README filenames
        let readmeVariants = ["README.md", "readme.md", "Readme.md", "README", "readme"]

        // Extract owner from fullName (format: "owner/repo")
        let components = repository.fullName.split(separator: "/")
        guard components.count == 2 else {
            self.loadError = "Invalid repository format"
            self.isLoading = false
            return
        }

        let owner = String(components[0])
        let repoName = String(components[1])

        Task {
            for variant in readmeVariants {
                do {
                    let content = try await fetchFileContent(
                        owner: owner,
                        repo: repoName,
                        path: variant,
                        token: token
                    )

                    await MainActor.run {
                        self.readmeContent = content
                        self.isLoading = false
                    }
                    return
                } catch {
                    // Try next variant
                    continue
                }
            }

            // No README found
            await MainActor.run {
                self.loadError = "This repository doesn't have a README file. Consider adding one to help others understand your project."
                self.isLoading = false
            }
        }
    }

    private func fetchFileContent(owner: String, repo: String, path: String, token: String) async throws -> String {
        let url = URL(string: "https://api.github.com/repos/\(owner)/\(repo)/contents/\(path)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NSError(domain: "ReadmeView", code: 404, userInfo: [NSLocalizedDescriptionKey: "File not found"])
        }

        struct GitHubFileResponse: Codable {
            let content: String
            let encoding: String
        }

        let fileResponse = try JSONDecoder().decode(GitHubFileResponse.self, from: data)

        if fileResponse.encoding == "base64" {
            guard let decodedData = Data(base64Encoded: fileResponse.content.replacingOccurrences(of: "\n", with: "")) else {
                throw NSError(domain: "ReadmeView", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to decode content"])
            }
            return String(data: decodedData, encoding: .utf8) ?? ""
        }

        return fileResponse.content
    }
}