import SwiftUI
import UniformTypeIdentifiers

// Enhanced File Browser with Upload/Download
struct EnhancedFileBrowserView: View {
    let repository: Repository
    @Binding var showingUpload: Bool
    @Binding var selectedFile: GitHubFile?

    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var files: [GitHubFile] = []
    @State private var currentPath: String = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedFiles: Set<String> = []
    @State private var showingFileViewer = false
    @State private var dragOver = false

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            FileToolbar(
                currentPath: currentPath,
                onUpload: { showingUpload = true },
                onNewFolder: createNewFolder,
                onRefresh: { loadFiles(at: currentPath) }
            )

            // Breadcrumb navigation
            FileBreadcrumbNavigation(
                repository: repository,
                currentPath: currentPath,
                onNavigate: { path in loadFiles(at: path) }
            )

            // File list
            if isLoading {
                LoadingView()
            } else if let error = errorMessage {
                ErrorStateView(message: error) {
                    loadFiles(at: currentPath)
                }
            } else {
                FileListView(
                    files: files,
                    selectedFiles: $selectedFiles,
                    onFileSelect: handleFileSelect,
                    onDownload: downloadFile
                )
            }
        }
        .onAppear {
            loadFiles(at: "")
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $dragOver) { providers in
            return handleFileDrop(providers: providers)
        }
        .sheet(isPresented: $showingUpload) {
            FileUploadSheet(
                repository: repository,
                currentPath: currentPath,
                onUpload: { uploadedFile in
                    loadFiles(at: currentPath)
                }
            )
        }
        .sheet(item: $selectedFile) { file in
            EnhancedFileViewerSheet(
                file: file,
                repository: repository,
                onEdit: { editedContent in
                    // Handle file editing
                    saveFileContent(file: file, content: editedContent)
                }
            )
        }
    }

    private func loadFiles(at path: String) {
        isLoading = true
        errorMessage = nil
        currentPath = path

        gitHubService.fetchRepositoryContents(repository: repository, path: path) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let fetchedFiles):
                    files = fetchedFiles.sorted { file1, file2 in
                        if file1.type == "dir" && file2.type != "dir" {
                            return true
                        } else if file1.type != "dir" && file2.type == "dir" {
                            return false
                        } else {
                            return file1.name.localizedCaseInsensitiveCompare(file2.name) == .orderedAscending
                        }
                    }
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func handleFileSelect(_ file: GitHubFile) {
        if file.type == "dir" {
            let newPath = currentPath.isEmpty ? file.name : "\(currentPath)/\(file.name)"
            loadFiles(at: newPath)
        } else {
            selectedFile = file
            showingFileViewer = true
        }
    }

    private func downloadFile(_ file: GitHubFile) {
        let savePanel = NSSavePanel()
        savePanel.nameFieldStringValue = file.name
        savePanel.begin { result in
            if result == .OK, let saveURL = savePanel.url {
                gitHubService.downloadFile(repository: repository, path: file.path) { result in
                    switch result {
                    case .failure(_):
                        // Download failed - error handling disabled for production
                        break
                    case .success(let data):
                        do {
                            if FileManager.default.fileExists(atPath: saveURL.path) {
                                try FileManager.default.removeItem(at: saveURL)
                            }
                            try data.write(to: saveURL)
                            // DEBUG: print("✅ File downloaded to: \(saveURL.path)")
                        } catch {
                            // DEBUG: print("❌ Failed to save file: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
    }

    private func createNewFolder() {
        // TODO: Implement folder creation via GitHub API
        // DEBUG: print("Create new folder at: \(currentPath)")
    }

    private func handleFileDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
                if let url = item as? URL {
                    uploadLocalFile(url: url)
                }
            }
        }
        return true
    }

    private func uploadLocalFile(url: URL) {
        let remotePath = currentPath.isEmpty ? url.lastPathComponent : "\(currentPath)/\(url.lastPathComponent)"
        gitHubService.uploadFile(
            repository: repository,
            localURL: url,
            remotePath: remotePath,
            message: "Upload \(url.lastPathComponent)"
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    loadFiles(at: currentPath)
                case .failure:
                    break
                }
            }
        }
    }

    private func saveFileContent(file: GitHubFile, content: String) {
        gitHubService.createOrUpdateFile(
            repository: repository,
            path: file.path,
            content: content,
            message: "Update \(file.name)",
            sha: file.sha
        ) { result in
            DispatchQueue.main.async {
                if case .success = result {
                    loadFiles(at: currentPath)
                }
            }
        }
    }
}

// File Toolbar
struct FileToolbar: View {
    let currentPath: String
    let onUpload: () -> Void
    let onNewFolder: () -> Void
    let onRefresh: () -> Void

    var body: some View {
        NNGCard {
            HStack {
                // Upload button
                Button(action: onUpload) {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "arrow.up.circle")
                        Text("Upload")
                    }
                }
                .buttonStyle(NNGPrimaryButton())

                // New folder button
                Button(action: onNewFolder) {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "folder.badge.plus")
                        Text("New Folder")
                    }
                }
                .buttonStyle(NNGSecondaryButton())

                Spacer()

                // Current path
                if !currentPath.isEmpty {
                    Text(currentPath)
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                // Refresh button
                Button(action: onRefresh) {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.lg)
        .padding(.top, NNGDesignSystem.spacing.lg)
    }
}

// File Breadcrumb Navigation
struct FileBreadcrumbNavigation: View {
    let repository: Repository
    let currentPath: String
    let onNavigate: (String) -> Void

    private var pathComponents: [String] {
        if currentPath.isEmpty {
            return []
        }
        return currentPath.components(separatedBy: "/")
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: NNGDesignSystem.spacing.sm) {
                // Root/Repository
                Button {
                    onNavigate("")
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "folder.fill")
                        Text(repository.name)
                    }
                }
                .buttonStyle(.plain)
                .foregroundColor(currentPath.isEmpty ? NNGDesignSystem.colors.textPrimary : NNGDesignSystem.colors.primary)

                // Path components
                ForEach(Array(pathComponents.enumerated()), id: \.offset) { index, component in
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    Button {
                        let newPath = pathComponents.prefix(index + 1).joined(separator: "/")
                        onNavigate(newPath)
                    } label: {
                        Text(component)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(index == pathComponents.count - 1 ? NNGDesignSystem.colors.textPrimary : NNGDesignSystem.colors.primary)
                }

                Spacer()
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.lg)
        .padding(.vertical, NNGDesignSystem.spacing.sm)
    }
}

// File List View
struct FileListView: View {
    let files: [GitHubFile]
    @Binding var selectedFiles: Set<String>
    let onFileSelect: (GitHubFile) -> Void
    let onDownload: (GitHubFile) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                ForEach(files) { file in
                    FileRowEnhanced(
                        file: file,
                        isSelected: selectedFiles.contains(file.id),
                        onSelect: { onFileSelect(file) },
                        onDownload: { onDownload(file) }
                    )
                }
            }
            .padding(NNGDesignSystem.spacing.lg)
        }
    }
}

// Enhanced File Row
struct FileRowEnhanced: View {
    let file: GitHubFile
    let isSelected: Bool
    let onSelect: () -> Void
    let onDownload: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            // File icon
            Image(systemName: file.iconName)
                .font(.title3)
                .foregroundColor(file.iconColor)
                .frame(width: 30)

            // File info
            VStack(alignment: .leading, spacing: 2) {
                Text(file.name)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    if !file.formattedSize.isEmpty {
                        Text(file.formattedSize)
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }

                    if file.type == "file" {
                        Text(file.fileExtension.uppercased())
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(file.iconColor.opacity(0.2))
                            )
                    }
                }
            }

            Spacer()

            // Actions (visible on hover)
            if isHovered && file.type != "dir" {
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    // Download button
                    Button {
                        onDownload()
                    } label: {
                        Image(systemName: "arrow.down.circle")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(.plain)

                    // View button
                    Button {
                        onSelect()
                    } label: {
                        Image(systemName: "eye")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Directory arrow
            if file.type == "dir" {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .fill(isHovered ? NNGDesignSystem.colors.textSecondary.opacity(0.1) : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .onTapGesture {
            onSelect()
        }
    }
}

// File Upload Sheet
struct FileUploadSheet: View {
    let repository: Repository
    let currentPath: String
    let onUpload: (GitHubFile) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var selectedFileURL: URL?
    @State private var commitMessage = ""
    @State private var isUploading = false

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            // Header
            HStack {
                Text("Upload File")
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
            }

            // File selection
            VStack(spacing: NNGDesignSystem.spacing.lg) {
                if let url = selectedFileURL {
                    HStack {
                        Image(systemName: "doc.fill")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                        Text(url.lastPathComponent)
                            .font(NNGDesignSystem.typography.bodyDefault)
                        Spacer()
                        Button("Change") {
                            selectFile()
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                            .fill(NNGDesignSystem.colors.primary.opacity(0.1))
                    )
                } else {
                    Button {
                        selectFile()
                    } label: {
                        VStack(spacing: NNGDesignSystem.spacing.lg) {
                            Image(systemName: "arrow.up.circle")
                                .font(.largeTitle)
                            Text("Select File to Upload")
                        }
                        .frame(maxWidth: .infinity, minHeight: 100)
                    }
                    .buttonStyle(.plain)
                    .background(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                            .stroke(style: StrokeStyle(lineWidth: 2, dash: [5]))
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    )
                }

                // Upload path
                HStack {
                    Text("Upload to:")
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    Text("/\(currentPath.isEmpty ? repository.name : "\(repository.name)/\(currentPath)")")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    Spacer()
                }

                // Commit message
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    Text("Commit Message")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    TextEditor(text: $commitMessage)
                        .frame(height: 80)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                .fill(NNGDesignSystem.colors.textSecondary.opacity(0.1))
                        )
                }
            }

            Spacer()

            // Upload button
            Button {
                uploadFile()
            } label: {
                if isUploading {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    HStack {
                        Image(systemName: "arrow.up.circle.fill")
                        Text("Upload File")
                    }
                }
            }
            .buttonStyle(NNGPrimaryButton())
            .disabled(selectedFileURL == nil || commitMessage.isEmpty || isUploading)
        }
        .padding(NNGDesignSystem.spacing.xxxl)
        .frame(width: 500, height: 400)
    }

    private func selectFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        if panel.runModal() == .OK {
            selectedFileURL = panel.url
        }
    }

    private func uploadFile() {
        guard let fileURL = selectedFileURL else { return }

        isUploading = true
        let remotePath = currentPath.isEmpty ? fileURL.lastPathComponent : "\(currentPath)/\(fileURL.lastPathComponent)"

        gitHubService.uploadFile(
            repository: repository,
            localURL: fileURL,
            remotePath: remotePath,
            message: commitMessage.isEmpty ? "Upload \(fileURL.lastPathComponent)" : commitMessage
        ) { result in
            DispatchQueue.main.async {
                isUploading = false
                if case .success = result {
                    dismiss()
                }
            }
        }
    }
}

// Enhanced File Viewer
struct EnhancedFileViewerSheet: View {
    let file: GitHubFile
    let repository: Repository
    let onEdit: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var fileContent = ""
    @State private var isLoading = true
    @State private var isEditing = false
    @State private var editedContent = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if isLoading {
                    ProgressView("Loading file...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    if isEditing {
                        TextEditor(text: $editedContent)
                            .font(.system(.body, design: .monospaced))
                    } else {
                        ScrollView {
                            Text(fileContent)
                                .font(.system(.body, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                        }
                    }
                }
            }
            .navigationTitle(file.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    HStack {
                        if isEditing {
                            Button("Cancel") {
                                editedContent = fileContent
                                isEditing = false
                            }

                            Button("Save") {
                                onEdit(editedContent)
                                isEditing = false
                            }
                            .buttonStyle(NNGPrimaryButton())
                        } else {
                            Button {
                                editedContent = fileContent
                                isEditing = true
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }

                            Button {
                                downloadFile()
                            } label: {
                                Label("Download", systemImage: "arrow.down.circle")
                            }
                        }
                    }
                }
            }
        }
        .onAppear {
            loadFileContent()
        }
    }

    private func loadFileContent() {
        gitHubService.fetchFileContent(file: file) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let content):
                    fileContent = content
                    editedContent = content
                case .failure(let error):
                    fileContent = "Failed to load file: \(error.localizedDescription)"
                }
            }
        }
    }

    private func downloadFile() {
        let savePanel = NSSavePanel()
        savePanel.nameFieldStringValue = file.name
        savePanel.begin { result in
            if result == .OK, let saveURL = savePanel.url {
                gitHubService.downloadFile(repository: repository, path: file.path) { result in
                    switch result {
                    case .success(let data):
                        do {
                            if FileManager.default.fileExists(atPath: saveURL.path) {
                                try FileManager.default.removeItem(at: saveURL)
                            }
                            try data.write(to: saveURL)
                        } catch {
                            // Write failed silently
                        }
                    case .failure(_):
                        break
                    }
                }
            }
        }
    }
}

// Loading View with skeleton rows
struct LoadingView: View {
    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.md) {
            ForEach(0..<8, id: \.self) { _ in
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(NNGDesignSystem.colors.border.opacity(0.2))
                        .frame(width: 28, height: 28)
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(NNGDesignSystem.colors.border.opacity(0.3))
                            .frame(width: 240, height: 12)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(NNGDesignSystem.colors.border.opacity(0.2))
                            .frame(width: 160, height: 10)
                    }
                    Spacer()
                    RoundedRectangle(cornerRadius: 6)
                        .fill(NNGDesignSystem.colors.border.opacity(0.2))
                        .frame(width: 80, height: 10)
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
    }
}

// Error State View
struct ErrorStateView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            Spacer()

            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(NNGDesignSystem.colors.error)

            Text("Unable to load files")
                .font(NNGDesignSystem.typography.h2)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Text(message)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                onRetry()
            }
            .buttonStyle(NNGPrimaryButton())

            Spacer()
        }
        .padding()
    }
}

// Commits View placeholder
struct CommitsView: View {
    let repository: Repository

    var body: some View {
        VStack {
            Text("Commits History")
                .font(NNGDesignSystem.typography.h1)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Text("Coming soon...")
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// Project Settings View placeholder
struct ProjectSettingsView: View {
    let project: ProjectItem
    @ObservedObject var projectManager: ProjectManager

    var body: some View {
        VStack {
            Text("Project Settings")
                .font(NNGDesignSystem.typography.h1)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Text("Manage project settings and permissions")
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
