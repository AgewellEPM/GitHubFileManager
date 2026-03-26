import SwiftUI
import AppKit

// Advanced repository list view following NN/g principles
struct NNGRepositoryListView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager

    @State private var searchText = ""
    @State private var sortType: RepositorySortType = .updated
    @State private var showSortMenu = false
    @State private var selectedRepository: Repository?
    @State private var showingUploadDialog = false

    private var filteredAndSortedRepositories: [Repository] {
        let searchResults = gitHubService.searchRepositories(query: searchText)
        return gitHubService.sortRepositories(searchResults, by: sortType)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Control bar
            ControlBarView(
                searchText: $searchText,
                sortType: $sortType,
                showSortMenu: $showSortMenu,
                repositoryCount: filteredAndSortedRepositories.count,
                totalCount: gitHubService.repositories.count,
                showingUploadDialog: $showingUploadDialog
            )

            // Repository list or skeletons
            ScrollView {
                LazyVStack(spacing: NNGDesignSystem.spacing.sm) {
                    if appState.isLoading && gitHubService.repositories.isEmpty {
                        ForEach(0..<6, id: \.self) { _ in
                            NNGCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(NNGDesignSystem.colors.border.opacity(0.3))
                                        .frame(width: 220, height: 16)
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(NNGDesignSystem.colors.border.opacity(0.2))
                                        .frame(width: 140, height: 12)
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(NNGDesignSystem.colors.border.opacity(0.2))
                                        .frame(height: 8)
                                    HStack(spacing: 12) {
                                        ForEach(0..<4, id: \.self) { _ in
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(NNGDesignSystem.colors.border.opacity(0.2))
                                                .frame(width: 80, height: 10)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    } else {
                        ForEach(filteredAndSortedRepositories) { repository in
                            RepositoryCardView(repository: repository)
                                .onTapGesture {
                                    selectedRepository = repository
                                    appState.selectedRepository = repository
                                    appState.navigateTo(.repositoryDetail, title: repository.name)
                                }
                        }

                        if filteredAndSortedRepositories.isEmpty && !gitHubService.repositories.isEmpty {
                            EmptySearchResultsView(searchText: searchText)
                        }
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
            }
            .background(NNGDesignSystem.colors.backgroundPrimary)
        }
        .onAppear {
            loadRepositoriesIfNeeded()
        }
        .refreshable {
            refreshRepositories()
        }
        .sheet(isPresented: $showingUploadDialog) {
            UploadProjectDialog()
        }
    }

    private func loadRepositoriesIfNeeded() {
        if gitHubService.repositories.isEmpty {
            loadRepositories()
        }
    }

    private func loadRepositories() {
        // NN/g: Enhanced loading with cancel option and retry capability
        appState.setLoading(
            "Loading repositories from GitHub...",
            canCancel: true,
            cancelAction: {
                // Note: In a real implementation, you'd cancel the network request here
                self.appState.clearMessages()
            }
        )

        gitHubService.fetchRepositories { success in
            if success {
                let count = self.gitHubService.repositories.count
                let message = count == 0 ? "No repositories found" : "Loaded \(count) repositories"
                self.appState.setSuccess(message)
            } else {
                // NN/g: Error recovery with specific retry action
                self.appState.setError(
                    "Failed to load repositories. Please check your internet connection and GitHub authentication.",
                    retryAction: {
                        self.loadRepositories()
                    }
                )
            }
        }
    }

    private func refreshRepositories() {
        // NN/g: Enhanced refresh with better feedback
        appState.setLoading(
            "Refreshing repositories...",
            canCancel: true,
            cancelAction: {
                self.appState.clearMessages()
            }
        )

        gitHubService.fetchRepositories { success in
            if success {
                let count = self.gitHubService.repositories.count
                self.appState.setSuccess("Refreshed \(count) repositories")
            } else {
                self.appState.setError(
                    "Failed to refresh repositories. Please try again.",
                    retryAction: {
                        self.refreshRepositories()
                    }
                )
            }
        }
    }
}

// Upload Project Dialog
struct UploadProjectDialog: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @EnvironmentObject var appState: AppState

    @State private var repositoryName = ""
    @State private var repositoryDescription = ""
    @State private var isPrivate = false
    @State private var selectedProjectFolder: URL?
    @State private var isUploading = false
    @State private var uploadProgress = 0.0
    @State private var uploadStatus = ""
    @State private var errorMessage = ""
    @State private var selectedLicense: LicenseOption = .none
    @State private var createdRepository: Repository?
    @State private var detectedNameSource: String? = nil
    @State private var detectedDescriptionSource: String? = nil

    enum LicenseOption: String, CaseIterable, Identifiable {
        case none = "None"
        case mit = "MIT"
        case apache2 = "Apache-2.0"
        case gpl3 = "GPL-3.0"
        case bsd3 = "BSD-3-Clause"
        case unlicense = "Unlicense"

        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    Text("Upload New Project")
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Create a new repository from a project folder")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(NNGSecondaryButton())
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(.ultraThinMaterial)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                    // Repository settings
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Repository Settings")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                            // Repository name
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("Repository Name")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                TextField("Enter repository name", text: $repositoryName)
                                    .textFieldStyle(.plain)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .padding(NNGDesignSystem.spacing.lg)
                                    .background(
                                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                            .fill(NNGDesignSystem.colors.backgroundSecondary)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                                    .stroke(NNGDesignSystem.colors.border, lineWidth: 1)
                                            )
                                    )

                                if let src = detectedNameSource, let folder = selectedProjectFolder {
                                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                                        Text("Auto-detected from: \(src)")
                                            .font(NNGDesignSystem.typography.caption)
                                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                        Button("Revert") {
                                            let fallback = gitHubService.sanitizeRepositoryName(folder.lastPathComponent)
                                            repositoryName = fallback
                                            detectedNameSource = nil
                                        }
                                        .buttonStyle(NNGTextButton())
                                    }
                                }
                            }

                            // Repository description
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("Description (optional)")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                ZStack(alignment: .topLeading) {
                                    TextEditor(text: $repositoryDescription)
                                        .font(NNGDesignSystem.typography.bodyDefault)
                                        .frame(minHeight: 80)
                                        .padding(NNGDesignSystem.spacing.lg)
                                        .background(Color.clear)

                                    if repositoryDescription.isEmpty {
                                        Text("Enter repository description")
                                            .font(NNGDesignSystem.typography.bodyDefault)
                                            .foregroundColor(NNGDesignSystem.colors.textSecondary.opacity(0.6))
                                            .padding(.horizontal, NNGDesignSystem.spacing.lg + 4)
                                            .padding(.vertical, NNGDesignSystem.spacing.lg + 8)
                                            .allowsHitTesting(false)
                                    }
                                }
                                .background(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                        .fill(NNGDesignSystem.colors.backgroundSecondary)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                                .stroke(NNGDesignSystem.colors.border, lineWidth: 1)
                                        )
                                )

                                if let src = detectedDescriptionSource {
                                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                                        Text("Auto-detected from: \(src)")
                                            .font(NNGDesignSystem.typography.caption)
                                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                        Button("Revert") {
                                            repositoryDescription = ""
                                            detectedDescriptionSource = nil
                                        }
                                        .buttonStyle(NNGTextButton())
                                    }
                                }
                            }

                            // License selection
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("License")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                Picker("License", selection: $selectedLicense) {
                                    ForEach(LicenseOption.allCases) { option in
                                        Text(option.rawValue).tag(option)
                                    }
                                }
                                .pickerStyle(.segmented)

                                if selectedLicense == .none {
                                    Text("Tip: Pick a license to add a LICENSE file on creation.")
                                        .font(NNGDesignSystem.typography.bodySmall)
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                }
                            }

                            // Privacy setting
                            HStack {
                                Toggle("Private repository", isOn: $isPrivate)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                Spacer()
                            }

                            // Summary
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("Summary")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                let safeName = gitHubService.sanitizeRepositoryName(repositoryName)

                                HStack(spacing: NNGDesignSystem.spacing.sm) {
                                    Text("Name:")
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                    if repositoryName.isEmpty {
                                        Text("—")
                                    } else if repositoryName != safeName {
                                        Text("\(repositoryName) → \(safeName)")
                                            .foregroundColor(NNGDesignSystem.colors.warning)
                                    } else {
                                        Text(repositoryName)
                                    }
                                }

                                HStack(spacing: NNGDesignSystem.spacing.sm) {
                                    Text("Visibility:")
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                    Text(isPrivate ? "Private" : "Public")
                                        .foregroundColor(isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success)
                                }

                                HStack(spacing: NNGDesignSystem.spacing.sm) {
                                    Text("License:")
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                    Text(selectedLicense.rawValue)
                                }
                            }
                        }
                    }

                    // Project folder selection
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Project Folder")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        VStack(spacing: NNGDesignSystem.spacing.lg) {
                            if let folder = selectedProjectFolder {
                                // Selected folder display
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundColor(NNGDesignSystem.colors.primary)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(folder.lastPathComponent)
                                            .font(NNGDesignSystem.typography.bodyDefault)
                                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                        Text(folder.path)
                                            .font(NNGDesignSystem.typography.bodySmall)
                                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                            .lineLimit(1)
                                    }

                                    Spacer()

                                    Button("Change") {
                                        selectProjectFolder()
                                    }
                                    .buttonStyle(NNGSecondaryButton())
                                }
                                .padding(NNGDesignSystem.spacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                        .fill(NNGDesignSystem.colors.primary.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                                .stroke(NNGDesignSystem.colors.primary.opacity(0.3), lineWidth: 1)
                                        )
                                )
                            } else {
                                // Folder selection button
                                Button {
                                    selectProjectFolder()
                                } label: {
                                    VStack(spacing: NNGDesignSystem.spacing.lg) {
                                        Image(systemName: "folder.badge.plus")
                                            .font(.system(size: 48))
                                            .foregroundColor(NNGDesignSystem.colors.primary)

                                        VStack(spacing: NNGDesignSystem.spacing.sm) {
                                            Text("Choose Project Folder")
                                                .font(NNGDesignSystem.typography.h4)
                                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                            Text("Select the folder containing your project files")
                                                .font(NNGDesignSystem.typography.bodyDefault)
                                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(NNGDesignSystem.spacing.xxxl)
                                }
                                .buttonStyle(.plain)
                                .background(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                                        .strokeBorder(NNGDesignSystem.colors.border, style: StrokeStyle(lineWidth: 2, dash: [10]))
                                )
                            }
                        }
                    }

                    // Upload progress
                    if isUploading {
                        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                            Text("Upload Progress")
                                .font(NNGDesignSystem.typography.h3)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                            VStack(spacing: NNGDesignSystem.spacing.sm) {
                                HStack {
                                    Text(uploadStatus)
                                        .font(NNGDesignSystem.typography.bodyDefault)
                                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                    Spacer()

                                    Text("\(Int(uploadProgress * 100))%")
                                        .font(NNGDesignSystem.typography.bodySmall)
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                }

                                GreenProgressBar(progress: uploadProgress)

                                if let repo = createdRepository {
                                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                                        Button {
                                            if let url = URL(string: repo.htmlURL) { NSWorkspace.shared.open(url) }
                                        } label: {
                                            HStack {
                                                Image(systemName: "safari")
                                                Text("View on GitHub")
                                            }
                                        }
                                        .buttonStyle(NNGSecondaryButton())

                                        Text(repo.visibilityText)
                                            .font(NNGDesignSystem.typography.caption)
                                            .foregroundColor(repo.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success)
                                            .padding(.horizontal, NNGDesignSystem.spacing.sm)
                                            .padding(.vertical, NNGDesignSystem.spacing.xs)
                                            .background(
                                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                                    .fill((repo.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success).opacity(0.1))
                                            )
                                    }
                                }
                            }
                        }
                    }

                    // Error message
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.error)
                            .padding(NNGDesignSystem.spacing.lg)
                            .background(
                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                    .fill(NNGDesignSystem.colors.error.opacity(0.1))
                            )
                    }

                    // Upload button
                    HStack {
                        Spacer()

                        Button("Create Repository & Upload") {
                            uploadProject()
                        }
                        .buttonStyle(NNGPrimaryButton())
                        .disabled(repositoryName.isEmpty || selectedProjectFolder == nil || isUploading)

                        Spacer()
                    }
                }
                .padding(NNGDesignSystem.spacing.xl)
            }
        }
        .frame(width: 600, height: 700)
        .background(NNGDesignSystem.colors.backgroundPrimary)
    }

    private func selectProjectFolder() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Select the project folder to upload"

        if panel.runModal() == .OK {
            selectedProjectFolder = panel.url
            if repositoryName.isEmpty, let folderName = panel.url?.lastPathComponent {
                repositoryName = folderName
            }
            if let folder = panel.url {
                autoDetectMetadata(from: folder)
            }
        }
    }

    private func uploadProject() {
        guard let projectFolder = selectedProjectFolder else { return }
        guard !repositoryName.isEmpty else { return }

        isUploading = true
        uploadProgress = 0.0
        uploadStatus = "Creating repository..."
        errorMessage = ""

        // Sanitize repository name prior to creation
        let safeName = gitHubService.sanitizeRepositoryName(repositoryName)
        if safeName.isEmpty {
            errorMessage = "Invalid repository name. Use letters, numbers, '-', '_' or '.', and avoid leading/trailing '.' or '-'."
            isUploading = false
            return
        }
        if safeName != repositoryName { repositoryName = safeName }

        // Step 1: Create the repository
        gitHubService.createRepository(
            name: safeName,
            description: repositoryDescription.isEmpty ? nil : repositoryDescription,
            isPrivate: isPrivate
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let repository):
                    self.createdRepository = repository
                    func uploadProjectFiles() {
                        self.uploadStatus = "Repository created! Uploading files..."
                        self.uploadProgress = 0.3
                        self.gitHubService.uploadProjectFolder(
                            repository: repository,
                            folderURL: projectFolder
                        ) { uploadResult in
                            DispatchQueue.main.async {
                                switch uploadResult {
                                case .success:
                                    self.uploadStatus = "Upload completed successfully!"
                                    self.uploadProgress = 1.0
                                    self.appState.lastCreatedRepository = repository
                                    self.appState.setSuccess("Created repository '\(repository.name)' and uploaded project files")
                                    // Open on GitHub for verification
                                    if let url = URL(string: repository.htmlURL) {
                                        NSWorkspace.shared.open(url)
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                        self.isUploading = false
                                        self.dismiss()
                                        self.gitHubService.fetchRepositories { _ in }
                                    }
                                case .failure(let error):
                                    self.isUploading = false
                                    self.errorMessage = "Failed to upload files: \(error.localizedDescription)"
                                    self.appState.setError("Upload failed: \(error.localizedDescription)")
                                }
                            }
                        }
                    }

                    if self.selectedLicense != .none {
                        self.uploadStatus = "Adding LICENSE..."
                        self.uploadProgress = 0.2
                        let licenseText = self.generateLicenseText(self.selectedLicense)
                        self.gitHubService.uploadFile(
                            repository: repository,
                            path: "LICENSE",
                            content: Data(licenseText.utf8),
                            message: "Add \(self.selectedLicense.rawValue) license"
                        ) { _ in
                            DispatchQueue.main.async { uploadProjectFiles() }
                        }
                    } else {
                        uploadProjectFiles()
                    }

                case .failure(let error):
                    self.isUploading = false
                    let errorMsg = error.localizedDescription
                    if errorMsg.contains("Invalid repository name") || errorMsg.contains("422") {
                        let suggestion = self.gitHubService.sanitizeRepositoryName(self.repositoryName)
                        self.errorMessage = "Invalid repository name. Suggested: \(suggestion)"
                    } else {
                        self.errorMessage = "Failed to create repository: \(errorMsg)"
                    }
                    self.appState.setError(self.errorMessage)
                }
            }
        }
    }

    private func generateLicenseText(_ option: LicenseOption) -> String {
        let year = Calendar.current.component(.year, from: Date())
        let owner = gitHubService.user?.login ?? "YOUR_NAME"
        switch option {
        case .none: return ""
        case .mit:
            return """
            MIT License

            Copyright (c) \(year) \(owner)

            Permission is hereby granted, free of charge, to any person obtaining a copy
            of this software and associated documentation files (the \"Software\"), to deal
            in the Software without restriction, including without limitation the rights
            to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
            copies of the Software, and to permit persons to whom the Software is
            furnished to do so, subject to the following conditions:

            The above copyright notice and this permission notice shall be included in all
            copies or substantial portions of the Software.

            THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
            IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
            FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
            AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
            LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
            OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
            SOFTWARE.
            """
        case .apache2:
            return """
            Apache License 2.0

            Copyright (c) \(year) \(owner)

            Licensed under the Apache License, Version 2.0 (the \"License\");
            you may not use this file except in compliance with the License.
            You may obtain a copy of the License at

                http://www.apache.org/licenses/LICENSE-2.0

            Unless required by applicable law or agreed to in writing, software
            distributed under the License is distributed on an \"AS IS\" BASIS,
            WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
            See the License for the specific language governing permissions and
            limitations under the License.
            """
        case .gpl3:
            return """
            GNU GENERAL PUBLIC LICENSE Version 3, 29 June 2007

            Copyright (c) \(year) \(owner)
            See <https://www.gnu.org/licenses/gpl-3.0.txt> for the full license text.
            """
        case .bsd3:
            return """
            BSD 3-Clause License

            Copyright (c) \(year), \(owner)
            All rights reserved.

            Redistribution and use in source and binary forms, with or without
            modification, are permitted provided that the following conditions are met:

            1. Redistributions of source code must retain the above copyright notice, this
               list of conditions and the following disclaimer.

            2. Redistributions in binary form must reproduce the above copyright notice,
               this list of conditions and the following disclaimer in the documentation
               and/or other materials provided with the distribution.

            3. Neither the name of the copyright holder nor the names of its
               contributors may be used to endorse or promote products derived from
               this software without specific prior written permission.

            THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS \"AS IS\"
            AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
            IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
            DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
            FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
            DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
            SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
            CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
            OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
            OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
            """
        case .unlicense:
            return """
            This is free and unencumbered software released into the public domain.

            Anyone is free to copy, modify, publish, use, compile, sell, or
            distribute this software, either in source code form or as a compiled
            binary, for any purpose, commercial or non-commercial, and by any
            means.

            For more information, please refer to <https://unlicense.org/>
            """
        }
    }

    // MARK: - Auto-detect metadata (name + description)
    private func autoDetectMetadata(from folder: URL) {
        // Prefer package.json fields if present
        let fm = FileManager.default
        let packageJSON = folder.appendingPathComponent("package.json")
        if fm.fileExists(atPath: packageJSON.path) {
            if let data = try? Data(contentsOf: packageJSON),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let pkgName = obj["name"] as? String, !pkgName.isEmpty {
                    // Only override name if it was empty or auto-set to folder name
                    let folderName = folder.lastPathComponent
                    if repositoryName.isEmpty || repositoryName == folderName {
                        let safe = gitHubService.sanitizeRepositoryName(pkgName)
                        if !safe.isEmpty { repositoryName = safe }
                        detectedNameSource = "package.json"
                    }
                }
                if let desc = obj["description"] as? String, !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if repositoryDescription.isEmpty {
                        repositoryDescription = String(desc.prefix(240))
                        detectedDescriptionSource = "package.json"
                    }
                }
            }
        }

        // Fallback: README.md first heading/line as description
        if repositoryDescription.isEmpty {
            let candidates = ["README.md", "Readme.md", "readme.md", "README", "README.txt"]
            if let readme = candidates
                .map({ folder.appendingPathComponent($0) })
                .first(where: { fm.fileExists(atPath: $0.path) }) {
                if let content = try? String(contentsOf: readme, encoding: .utf8) {
                    let lines = content.components(separatedBy: .newlines)
                    // Prefer first Markdown H1 title or first non-empty line
                    if let titleLine = lines.first(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("# ") }) {
                        let title = titleLine.replacingOccurrences(of: "# ", with: "").trimmingCharacters(in: .whitespaces)
                        if !title.isEmpty {
                            repositoryDescription = String(title.prefix(200))
                            detectedDescriptionSource = "README"
                        }
                    }
                    if repositoryDescription.isEmpty {
                        if let firstLine = lines.first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                            repositoryDescription = String(firstLine.trimmingCharacters(in: .whitespaces).prefix(200))
                            detectedDescriptionSource = "README"
                        }
                    }
                }
            }
        }

        // Additional manifests: pyproject.toml (PEP 621), Poetry, Cargo.toml, pubspec.yaml
        detectFromPyProject(folder)
        detectFromCargo(folder)
        detectFromPubspec(folder)
        detectFromSetupCfg(folder)
        detectFromComposer(folder)

        // Git metadata: .git/description and remote URL parsing
        detectFromGit(folder)
    }

    private func detectFromSetupCfg(_ folder: URL) {
        guard repositoryName.isEmpty || repositoryName == folder.lastPathComponent || repositoryDescription.isEmpty else { return }
        let file = folder.appendingPathComponent("setup.cfg")
        guard FileManager.default.fileExists(atPath: file.path), let txt = try? String(contentsOf: file) else { return }
        // Read [metadata] name, description
        if repositoryName.isEmpty || repositoryName == folder.lastPathComponent {
            if let name = firstMatch(in: txt, pattern: #"(?ms)\[metadata\][^\[]*?name\s*=\s*([^\r\n]+)"#) {
                let safe = gitHubService.sanitizeRepositoryName(name.trimmingCharacters(in: .whitespaces))
                if !safe.isEmpty { repositoryName = safe; detectedNameSource = "setup.cfg" }
            }
        }
        if repositoryDescription.isEmpty {
            if let desc = firstMatch(in: txt, pattern: #"(?ms)\[metadata\][^\[]*?description\s*=\s*([^\r\n]+)"#) {
                let trimmed = desc.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { repositoryDescription = String(trimmed.prefix(240)); detectedDescriptionSource = "setup.cfg" }
            }
        }
    }

    private func detectFromComposer(_ folder: URL) {
        guard repositoryName.isEmpty || repositoryName == folder.lastPathComponent || repositoryDescription.isEmpty else { return }
        let file = folder.appendingPathComponent("composer.json")
        guard FileManager.default.fileExists(atPath: file.path), let data = try? Data(contentsOf: file),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if (repositoryName.isEmpty || repositoryName == folder.lastPathComponent), let compName = obj["name"] as? String {
            // name is typically vendor/package
            let last = compName.split(separator: "/").last.map(String.init) ?? compName
            let safe = gitHubService.sanitizeRepositoryName(last)
            if !safe.isEmpty { repositoryName = safe; detectedNameSource = "composer.json" }
        }
        if repositoryDescription.isEmpty, let desc = obj["description"] as? String, !desc.isEmpty {
            repositoryDescription = String(desc.prefix(240))
            detectedDescriptionSource = "composer.json"
        }
    }

    private func detectFromPyProject(_ folder: URL) {
        guard repositoryName.isEmpty || repositoryName == folder.lastPathComponent || repositoryDescription.isEmpty else { return }
        let file = folder.appendingPathComponent("pyproject.toml")
        guard FileManager.default.fileExists(atPath: file.path), let txt = try? String(contentsOf: file) else { return }
        // Naively detect [project] or [tool.poetry] name/description
        if repositoryName.isEmpty || repositoryName == folder.lastPathComponent {
            if let name = firstMatch(in: txt, pattern: #"(?m)^name\s*=\s*"([^"]+)""#) {
                let safe = gitHubService.sanitizeRepositoryName(name)
                if !safe.isEmpty { repositoryName = safe }
                detectedNameSource = "pyproject.toml"
            }
        }
        if repositoryDescription.isEmpty {
            if let desc = firstMatch(in: txt, pattern: #"(?m)^description\s*=\s*"([^"]+)""#) {
                if !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    repositoryDescription = String(desc.prefix(240))
                    detectedDescriptionSource = "pyproject.toml"
                }
            }
        }
    }

    private func detectFromCargo(_ folder: URL) {
        guard repositoryName.isEmpty || repositoryName == folder.lastPathComponent || repositoryDescription.isEmpty else { return }
        let file = folder.appendingPathComponent("Cargo.toml")
        guard FileManager.default.fileExists(atPath: file.path), let txt = try? String(contentsOf: file) else { return }
        // Look for name/description under [package]
        if repositoryName.isEmpty || repositoryName == folder.lastPathComponent {
            if let name = firstMatch(in: txt, pattern: #"(?m)^name\s*=\s*"([^"]+)""#) {
                let safe = gitHubService.sanitizeRepositoryName(name)
                if !safe.isEmpty { repositoryName = safe }
                detectedNameSource = "Cargo.toml"
            }
        }
        if repositoryDescription.isEmpty {
            if let desc = firstMatch(in: txt, pattern: #"(?m)^description\s*=\s*"([^"]+)""#) {
                if !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    repositoryDescription = String(desc.prefix(240))
                    detectedDescriptionSource = "Cargo.toml"
                }
            }
        }
    }

    private func detectFromPubspec(_ folder: URL) {
        guard repositoryName.isEmpty || repositoryName == folder.lastPathComponent || repositoryDescription.isEmpty else { return }
        let file = folder.appendingPathComponent("pubspec.yaml")
        guard FileManager.default.fileExists(atPath: file.path), let txt = try? String(contentsOf: file) else { return }
        if repositoryName.isEmpty || repositoryName == folder.lastPathComponent {
            if let name = firstMatch(in: txt, pattern: #"(?m)^name\s*:\s*([A-Za-z0-9._-]+)"#) {
                let safe = gitHubService.sanitizeRepositoryName(name)
                if !safe.isEmpty { repositoryName = safe }
                detectedNameSource = "pubspec.yaml"
            }
        }
        if repositoryDescription.isEmpty {
            if let desc = firstMatch(in: txt, pattern: #"(?m)^description\s*:\s*(.+)$"#) {
                let trimmed = desc.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { repositoryDescription = String(trimmed.prefix(240)); detectedDescriptionSource = "pubspec.yaml" }
            }
        }
    }

    private func detectFromGit(_ folder: URL) {
        let gitDir = folder.appendingPathComponent(".git")
        let fm = FileManager.default
        // .git/description
        if repositoryDescription.isEmpty {
            let descFile = gitDir.appendingPathComponent("description")
            if fm.fileExists(atPath: descFile.path), let txt = try? String(contentsOf: descFile) {
                if let firstLine = txt.components(separatedBy: .newlines).first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                    repositoryDescription = String(firstLine.trimmingCharacters(in: .whitespaces).prefix(200))
                    detectedDescriptionSource = ".git/description"
                }
            }
        }
        // .git/config remote URL
        if repositoryName.isEmpty || repositoryName == folder.lastPathComponent {
            let cfg = gitDir.appendingPathComponent("config")
            if fm.fileExists(atPath: cfg.path), let txt = try? String(contentsOf: cfg) {
                if let urlLine = txt.components(separatedBy: .newlines).first(where: { $0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("url =") }) {
                    let parts = urlLine.components(separatedBy: "=")
                    if parts.count >= 2 {
                        let urlStr = parts[1].trimmingCharacters(in: .whitespaces)
                        let name = deriveRepoName(from: urlStr)
                        if !name.isEmpty {
                            let safe = gitHubService.sanitizeRepositoryName(name)
                            if !safe.isEmpty { repositoryName = safe; detectedNameSource = "git remote URL" }
                        }
                    }
                }
            }
        }
    }

    private func deriveRepoName(from remoteURL: String) -> String {
        var str = remoteURL
        if str.hasSuffix(".git") { str = String(str.dropLast(4)) }
        // Handle git@github.com:user/repo and https URLs
        if let lastSlash = str.split(separator: "/").last {
            return String(lastSlash.split(separator: ":").last ?? lastSlash)
        }
        if let lastColon = str.split(separator: ":").last { return String(lastColon) }
        return ""
    }

    private func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let range = NSRange(location: 0, length: text.utf16.count)
        if let m = regex.firstMatch(in: text, options: [], range: range) {
            let r = m.range(at: 1)
            if let sw = Range(r, in: text) { return String(text[sw]) }
        }
        return nil
    }
}

// Green progress bar that fills 0–100%
struct GreenProgressBar: View {
    var progress: Double // 0.0 ... 1.0

    var clamped: Double { min(max(progress, 0.0), 1.0) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = max(8, geo.size.height)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                    .fill(NNGDesignSystem.colors.backgroundSecondary)
                    .frame(height: height)

                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                    .fill(NNGDesignSystem.colors.success)
                    .frame(width: width * clamped, height: height)
                    .animation(.easeInOut(duration: 0.25), value: clamped)
            }
        }
        .frame(height: 12)
        .accessibilityLabel("Upload progress")
        .accessibilityValue("\(Int(clamped * 100)) percent")
    }
}

// Control bar with search and sorting
struct ControlBarView: View {
    @EnvironmentObject var appState: AppState
    @Binding var searchText: String
    @Binding var sortType: RepositorySortType
    @Binding var showSortMenu: Bool
    let repositoryCount: Int
    let totalCount: Int
    @Binding var showingUploadDialog: Bool
    @State private var showingCLISettings = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: NNGDesignSystem.spacing.lg) {
                // Search field
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    TextField("Search repositories...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .accessibilityLabel("Search repositories")
                        .accessibilityHint("Type to filter repositories by name, description, or language")
                        // NN/g: Clear search shortcut
                        .keyboardShortcut("f", modifiers: .command)
                }
                .padding(.horizontal, NNGDesignSystem.spacing.lg)
                .padding(.vertical, NNGDesignSystem.spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .fill(NNGDesignSystem.colors.backgroundSecondary)
                        .overlay(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                .stroke(NNGDesignSystem.colors.textSecondary.opacity(0.3), lineWidth: 1)
                        )
                )

                // Sort menu
                Menu {
                    ForEach(RepositorySortType.allCases, id: \.self) { type in
                        Button {
                            sortType = type
                        } label: {
                            HStack {
                                Label(type.rawValue, systemImage: type.icon)
                                if sortType == type {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: sortType.icon)
                        Text("Sort: \(sortType.rawValue)")
                            .font(NNGDesignSystem.typography.bodyDefault)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .foregroundColor(NNGDesignSystem.colors.primary)
                    .padding(.horizontal, NNGDesignSystem.spacing.lg)
                    .padding(.vertical, NNGDesignSystem.spacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                            .stroke(NNGDesignSystem.colors.primary.opacity(0.3), lineWidth: 1)
                    )
                }
                .accessibilityLabel("Sort repositories")
                .accessibilityValue(sortType.rawValue)
            }
            .padding(.horizontal, NNGDesignSystem.spacing.xl)
            .padding(.vertical, NNGDesignSystem.spacing.lg)

            // Results summary
            HStack {
                Text("Showing \(repositoryCount) of \(totalCount) repositories")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                Spacer()

                // API Settings menu
                Menu {
                    Button("🧠 OpenAI Settings") {
                        appState.navigateTo(.settings, title: "Settings")
                    }
                    Divider()
                    Button("⚡ Claude Code CLI") {
                        showingCLISettings = true
                    }
                    Button("🤖 Codex CLI") {
                        showingCLISettings = true
                    }
                    Button("💎 Gemini CLI") {
                        showingCLISettings = true
                    }
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "brain")
                        Text("AI Settings")
                    }
                }
                .buttonStyle(NNGSecondaryButton())
                .help("Configure AI services and CLIs")

                // Library button
                Button {
                    appState.navigateTo(.library, title: "Library")
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "building.columns")
                        Text("Library")
                    }
                }
                .buttonStyle(NNGSecondaryButton())
                .help("View checked-out projects")

                // Upload new repository button
                Button("Upload Project") {
                    showingUploadDialog = true
                }
                .buttonStyle(NNGPrimaryButton())
                .keyboardShortcut("u", modifiers: .command)
                .help("Upload a new project to create a repository (⌘U)")
                .accessibilityLabel("Upload new project")
                .accessibilityHint("Creates a new GitHub repository from a local project folder")

                if !searchText.isEmpty {
                    Button("Clear search") {
                        searchText = ""
                    }
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.primary)
                }
            }
            .padding(.horizontal, NNGDesignSystem.spacing.xl)
            .padding(.bottom, NNGDesignSystem.spacing.sm)

            Divider()
                .background(NNGDesignSystem.colors.textSecondary.opacity(0.2))
        }
        .background(NNGDesignSystem.colors.backgroundSecondary)
        .sheet(isPresented: $showingCLISettings) {
            CLISettingsDialog()
        }
    }
}

// Individual repository card
struct RepositoryCardView: View {
    let repository: Repository
    @State private var showingInviteDialog = false
    @State private var isCheckingOut = false
    @State private var showingTransferAnimation = false
    @StateObject private var librarySystem = LibrarySystem.shared
    @StateObject private var database = LibraryDatabase.shared
    @EnvironmentObject var appState: AppState

    private func checkOutRepository(_ repository: Repository) {
        // Check if user can check out
        let userName = NSUserName()
        let permission = database.canCheckOut(repository: repository, user: userName)

        if !permission.allowed {
            appState.setError(permission.reason ?? "Cannot check out this repository")
            return
        }

        isCheckingOut = true
        showingTransferAnimation = true

        // Show animation for 2 seconds before actual checkout
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            appState.setLoading("Checking out \(repository.name)...", canCancel: false)

            // Use the database checkout system
            let userEmail = UserDefaults.standard.string(forKey: "github_user_email")
            let result = database.checkOut(
                repository: repository,
                user: userName,
                userEmail: userEmail,
                duration: 7 * 24 * 60 * 60 // 7 days default
            )

            DispatchQueue.main.async {
                switch result {
                case .success(let checkout):
                    appState.lastCheckout = checkout
                    appState.setLoading("Downloading \(repository.name) files...", canCancel: false)

                    // Download the actual files
                    librarySystem.checkOutProject(repository) { downloadResult in
                        DispatchQueue.main.async {
                            isCheckingOut = false
                            appState.clearLoading()

                            switch downloadResult {
                            case .success(_):
                                appState.setSuccess("Successfully checked out \(repository.name). Return by: \(formatDate(checkout.expectedReturnDate ?? Date()))")
                            case .failure(let error):
                                appState.setSuccess("Checked out \(repository.name) (download issue: \(error.localizedDescription)). Return by: \(formatDate(checkout.expectedReturnDate ?? Date()))")
                            }
                        }
                    }

                case .failure(let error):
                    isCheckingOut = false
                    appState.clearLoading()
                    appState.setError(error.localizedDescription)
                }
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                // Header with name and visibility
                HStack {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                        Text(repository.name)
                            .font(NNGDesignSystem.typography.h2)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Text(repository.fullName)
                            .font(NNGDesignSystem.typography.caption)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }

                    Spacer()

                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        // Check-out button or status
                        if let activeCheckout = database.activeCheckouts.first(where: { $0.repositoryFullName == repository.fullName }) {
                            // Already checked out - show who has it
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Image(systemName: activeCheckout.isLocked ? "lock.fill" : "person.fill")
                                    Text(activeCheckout.checkedOutBy == NSUserName() ? "You have it" : activeCheckout.checkedOutBy)
                                }
                                .font(.caption)
                                .foregroundColor(activeCheckout.checkedOutBy == NSUserName() ? .green : .orange)

                                if let returnDate = activeCheckout.expectedReturnDate {
                                    Text("Due: \(formatDate(returnDate))")
                                        .font(.caption2)
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(activeCheckout.checkedOutBy == NSUserName() ? Color.green.opacity(0.2) : Color.orange.opacity(0.2))
                            )
                        } else {
                            // Not checked out - show button
                            Button {
                                checkOutRepository(repository)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.down.circle")
                                    Text("Check Out")
                                }
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.blue)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(isCheckingOut)
                            .help("Check out this repository to work locally")
                        }

                        // Share/Invite button (compact)
                        Button {
                            showingInviteDialog = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "person.badge.plus")
                                Text("Invite")
                                    .font(NNGDesignSystem.typography.caption)
                            }
                            .foregroundColor(NNGDesignSystem.colors.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(NNGDesignSystem.colors.hover)
                            )
                        }
                        .buttonStyle(.plain)
                        .help("Share repository or invite collaborators")

                        // Visibility badge
                        Text(repository.visibilityText)
                            .font(NNGDesignSystem.typography.caption)
                            .foregroundColor(repository.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success)
                            .padding(.horizontal, NNGDesignSystem.spacing.sm)
                            .padding(.vertical, NNGDesignSystem.spacing.xs)
                            .background(
                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                    .fill((repository.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success).opacity(0.1))
                            )
                    }
                }

                // Description
                if let description = repository.description, !description.isEmpty {
                    Text(description)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .lineLimit(2)
                }

                // Metadata row
                HStack(spacing: NNGDesignSystem.spacing.xl) {
                    MetadataItem(icon: "chevron.left.forwardslash.chevron.right", text: repository.languageDisplay, color: languageColor(repository.language))
                    MetadataItem(icon: "star", text: "\(repository.stargazersCount)", color: NNGDesignSystem.colors.textSecondary)
                    MetadataItem(icon: "tuningfork", text: "\(repository.forksCount)", color: NNGDesignSystem.colors.textSecondary)
                    MetadataItem(icon: "externaldrive", text: repository.formattedSize, color: NNGDesignSystem.colors.textSecondary)

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        Text("Updated \(repository.formattedUpdatedDate)")
                    }
                    .font(NNGDesignSystem.typography.caption)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                // Checkout download progress for this repository
                if librarySystem.isDownloading && librarySystem.currentRepositoryFullName == repository.fullName {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                        HStack {
                            Text("Downloading…")
                                .font(NNGDesignSystem.typography.caption)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            Spacer()
                            Text("\(Int(librarySystem.downloadProgress * 100))%")
                                .font(NNGDesignSystem.typography.caption)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }
                        GreenProgressBar(progress: librarySystem.downloadProgress)
                        if !librarySystem.downloadingFile.isEmpty {
                            Text(librarySystem.downloadingFile)
                                .font(NNGDesignSystem.typography.caption)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Repository \(repository.name)")
        .accessibilityHint("Tap to view repository details")
        .accessibilityAddTraits(.isButton)
        .sheet(isPresented: $showingInviteDialog) {
            InviteCollaboratorDialog(repository: repository)
        }
        .overlay(
            ZStack {
                if showingTransferAnimation {
                    FileTransferAnimation(
                        isCheckingOut: true,
                        fileName: repository.name,
                        isAnimating: $showingTransferAnimation
                    )
                }
            }
        )
    }

    private func languageColor(_ language: String?) -> Color {
        // Simple language color mapping
        switch language?.lowercased() {
        case "swift": return .orange
        case "python": return .blue
        case "javascript": return .yellow
        case "typescript": return .blue
        case "java": return .red
        case "go": return .cyan
        case "rust": return .orange
        case "c++", "c": return .blue
        default: return NNGDesignSystem.colors.textSecondary
        }
    }
}

struct MetadataItem: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.xs) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)

            Text(text)
                .font(NNGDesignSystem.typography.caption)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
    }
}

// Empty search results view
struct EmptySearchResultsView: View {
    let searchText: String

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(NNGDesignSystem.colors.textSecondary.opacity(0.5))

            VStack(spacing: NNGDesignSystem.spacing.sm) {
                Text("No repositories found")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text("No repositories match \"\(searchText)\"")
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                Text("Try adjusting your search terms or browse all repositories")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

// Invite Collaborator Dialog
struct InviteCollaboratorDialog: View {
    let repository: Repository
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @EnvironmentObject var appState: AppState

    @State private var username = ""
    @State private var selectedPermission = "push"
    @State private var isInviting = false
    @State private var errorMessage = ""
    @State private var collaborators: [GitHubCollaborator] = []
    @State private var isLoadingCollaborators = true

    private let permissions = [
        ("pull", "Read", "Can view and clone the repository"),
        ("triage", "Triage", "Can read and manage issues and pull requests"),
        ("push", "Write", "Can read, clone, and push to the repository"),
        ("maintain", "Maintain", "Can manage the repository without access to sensitive actions"),
        ("admin", "Admin", "Full access to the repository including settings")
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    Text("Share Repository")
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Invite collaborators to \(repository.name)")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(NNGSecondaryButton())
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(.ultraThinMaterial)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                    // Repository link section
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Repository Link")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        HStack {
                            Text(repository.htmlURL)
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .padding(NNGDesignSystem.spacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                        .fill(NNGDesignSystem.colors.backgroundSecondary)
                                )
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Button("Copy") {
                                NSPasteboard.general.setString(repository.htmlURL, forType: .string)
                                appState.setSuccess("Repository link copied to clipboard")
                            }
                            .buttonStyle(NNGSecondaryButton())
                        }
                    }

                    // Invite collaborator section
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Invite Collaborator")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                            // Username input
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("GitHub Username")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                TextField("Enter GitHub username", text: $username)
                                    .textFieldStyle(.plain)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .padding(NNGDesignSystem.spacing.lg)
                                    .background(
                                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                            .fill(NNGDesignSystem.colors.backgroundSecondary)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                                    .stroke(NNGDesignSystem.colors.border, lineWidth: 1)
                                            )
                                    )
                            }

                            // Permission selection
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                Text("Permission Level")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                VStack(spacing: NNGDesignSystem.spacing.sm) {
                                    ForEach(permissions, id: \.0) { permission in
                                        let (value, title, description) = permission
                                        PermissionOptionView(
                                            value: value,
                                            title: title,
                                            description: description,
                                            isSelected: selectedPermission == value
                                        ) {
                                            selectedPermission = value
                                        }
                                    }
                                }
                            }

                            // Error message
                            if !errorMessage.isEmpty {
                                Text(errorMessage)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.error)
                                    .padding(NNGDesignSystem.spacing.lg)
                                    .background(
                                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                            .fill(NNGDesignSystem.colors.error.opacity(0.1))
                                    )
                            }

                            // Invite button
                            HStack {
                                Spacer()

                                Button {
                                    inviteCollaborator()
                                } label: {
                                    if isInviting {
                                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                            Text("Sending Invitation...")
                                        }
                                    } else {
                                        Text("Send Invitation")
                                    }
                                }
                                .buttonStyle(NNGPrimaryButton())
                                .disabled(username.isEmpty || isInviting)

                                Spacer()
                            }
                        }
                    }

                    // Current collaborators section
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Current Collaborators")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        if isLoadingCollaborators {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Loading collaborators...")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                            .padding(NNGDesignSystem.spacing.lg)
                        } else if collaborators.isEmpty {
                            Text("No collaborators found")
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .padding(NNGDesignSystem.spacing.lg)
                        } else {
                            VStack(spacing: NNGDesignSystem.spacing.sm) {
                                ForEach(collaborators) { collaborator in
                                    CollaboratorRowView(collaborator: collaborator)
                                }
                            }
                        }
                    }
                }
                .padding(NNGDesignSystem.spacing.xl)
            }
        }
        .frame(width: 600, height: 700)
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .onAppear {
            loadCollaborators()
        }
    }

    private func inviteCollaborator() {
        guard !username.isEmpty else { return }

        isInviting = true
        errorMessage = ""

        gitHubService.inviteCollaborator(to: repository, username: username, permission: selectedPermission) { result in
            DispatchQueue.main.async {
                isInviting = false
                switch result {
                case .success(let message):
                    appState.setSuccess(message)
                    username = ""
                    loadCollaborators() // Refresh collaborators list
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func loadCollaborators() {
        isLoadingCollaborators = true
        gitHubService.fetchCollaborators(for: repository) { result in
            DispatchQueue.main.async {
                isLoadingCollaborators = false
                switch result {
                case .success(let fetchedCollaborators):
                    collaborators = fetchedCollaborators
                case .failure(_):
                    // Failed to load collaborators - error handling disabled for production
                    break
                }
            }
        }
    }
}

struct PermissionOptionView: View {
    let value: String
    let title: String
    let description: String
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button {
            onSelect()
        } label: {
            HStack(spacing: NNGDesignSystem.spacing.lg) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textSecondary)
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text(description)
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()
            }
            .padding(NNGDesignSystem.spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                    .fill(isSelected ? NNGDesignSystem.colors.primary.opacity(0.05) : NNGDesignSystem.colors.backgroundSecondary)
                    .overlay(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                            .stroke(isSelected ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.border, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct CollaboratorRowView: View {
    let collaborator: GitHubCollaborator

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            AsyncImage(url: URL(string: collaborator.avatarURL ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(NNGDesignSystem.colors.backgroundSecondary)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    )
            }
            .frame(width: 32, height: 32)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(collaborator.login)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(collaborator.permissions?.displayName ?? collaborator.type)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }

            Spacer()

            Text(collaborator.type)
                .font(NNGDesignSystem.typography.caption)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                .padding(.horizontal, NNGDesignSystem.spacing.sm)
                .padding(.vertical, NNGDesignSystem.spacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                        .fill(NNGDesignSystem.colors.backgroundSecondary)
                )
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .fill(NNGDesignSystem.colors.backgroundSecondary)
        )
    }
}

// CLI Settings Dialog
struct CLISettingsDialog: View {
    @Environment(\.dismiss) private var dismiss
    @State private var claudeCodePath = "/usr/local/bin/claude"
    @State private var codexPath = "/usr/local/bin/codex"
    @State private var geminiPath = "/usr/local/bin/gemini"
    @State private var claudeCodeConnected = false
    @State private var codexConnected = false
    @State private var geminiConnected = false

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                Text("AI CLI Connections")
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text("Connect external AI command-line tools for enhanced development capabilities")
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                // Claude Code CLI
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                    HStack {
                        Image(systemName: "terminal")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                        Text("Claude Code CLI")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        Spacer()
                        Circle()
                            .fill(claudeCodeConnected ? NNGDesignSystem.colors.success : NNGDesignSystem.colors.error)
                            .frame(width: 8, height: 8)
                    }

                    TextField("CLI Path", text: $claudeCodePath)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    HStack {
                        Button("Test Connection") {
                            testClaudeCode()
                        }
                        .buttonStyle(NNGSecondaryButton())

                        Button("Install Guide") {
                            openClaudeCodeGuide()
                        }
                        .buttonStyle(NNGSecondaryButton())
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                // Codex CLI
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                    HStack {
                        Image(systemName: "cpu")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                        Text("Codex CLI")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        Spacer()
                        Circle()
                            .fill(codexConnected ? NNGDesignSystem.colors.success : NNGDesignSystem.colors.error)
                            .frame(width: 8, height: 8)
                    }

                    TextField("CLI Path", text: $codexPath)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    HStack {
                        Button("Test Connection") {
                            testCodex()
                        }
                        .buttonStyle(NNGSecondaryButton())

                        Button("Install Guide") {
                            openCodexGuide()
                        }
                        .buttonStyle(NNGSecondaryButton())
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                // Gemini CLI
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                    HStack {
                        Image(systemName: "diamond")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                        Text("Gemini CLI")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        Spacer()
                        Circle()
                            .fill(geminiConnected ? NNGDesignSystem.colors.success : NNGDesignSystem.colors.error)
                            .frame(width: 8, height: 8)
                    }

                    TextField("CLI Path", text: $geminiPath)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    HStack {
                        Button("Test Connection") {
                            testGemini()
                        }
                        .buttonStyle(NNGSecondaryButton())

                        Button("Install Guide") {
                            openGeminiGuide()
                        }
                        .buttonStyle(NNGSecondaryButton())
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                Spacer()
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(NNGDesignSystem.colors.backgroundPrimary)
            .navigationTitle("AI CLI Settings")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(NNGPrimaryButton())
                }
            }
        }
        .frame(minWidth: 500, minHeight: 600)
    }

    private func testClaudeCode() {
        // Test Claude Code CLI connection
        claudeCodeConnected = FileManager.default.fileExists(atPath: claudeCodePath)
    }

    private func testCodex() {
        // Test Codex CLI connection
        codexConnected = FileManager.default.fileExists(atPath: codexPath)
    }

    private func testGemini() {
        // Test Gemini CLI connection
        geminiConnected = FileManager.default.fileExists(atPath: geminiPath)
    }

    private func openClaudeCodeGuide() {
        if let url = URL(string: "https://docs.claude.ai/en/docs/claude-code") {
            NSWorkspace.shared.open(url)
        }
    }

    private func openCodexGuide() {
        if let url = URL(string: "https://openai.com/blog/openai-codex") {
            NSWorkspace.shared.open(url)
        }
    }

    private func openGeminiGuide() {
        if let url = URL(string: "https://ai.google.dev/gemini-api") {
            NSWorkspace.shared.open(url)
        }
    }
}
