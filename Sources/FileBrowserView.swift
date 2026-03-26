import SwiftUI

// File Browser for viewing repository files
struct FileBrowserView: View {
    let repository: Repository
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var files: [GitHubFile] = []
    @State private var currentPath: String = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedFile: GitHubFile?
    @State private var showingFileViewer = false
    @State private var showingUploadPicker = false
    @State private var isUploading = false
    @State private var uploadProgress: Double = 0.0
    @State private var uploadStatus: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Back button header
            HStack {
                Button {
                    appState.navigateBack()
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: "chevron.left")
                        Text("Back to Repository")
                    }
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.primary)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, NNGDesignSystem.spacing.xl)
                .padding(.vertical, NNGDesignSystem.spacing.lg)

                Spacer()
            }
            .background(.ultraThinMaterial)

            // Header with repository info and path
            FileNavigationHeader(
                repository: repository,
                currentPath: currentPath,
                onPathChange: { newPath in
                    loadFiles(at: newPath)
                }
            )

            // Upload section
            UploadSection(
                currentPath: currentPath,
                repository: repository,
                isUploading: $isUploading,
                uploadProgress: $uploadProgress,
                uploadStatus: $uploadStatus,
                onFilesUploaded: {
                    // Refresh file list after upload
                    loadFiles(at: currentPath)
                }
            )

            // File list
            ScrollView {
                LazyVStack(spacing: NNGDesignSystem.spacing.sm) {
                    ForEach(files) { file in
                        FileRowView(file: file) {
                            if file.type == "dir" {
                                // Navigate to directory
                                let newPath = currentPath.isEmpty ? file.name : "\(currentPath)/\(file.name)"
                                loadFiles(at: newPath)
                            } else {
                                // Open file
                                selectedFile = file
                                showingFileViewer = true
                            }
                        }
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
            }

            if isLoading {
                LoadingFilesView()
            }

            if let errorMessage = errorMessage {
                ErrorView(message: errorMessage) {
                    loadFiles(at: currentPath)
                }
            }
        }
        .onAppear {
            loadFiles(at: "")
        }
        .sheet(item: $selectedFile) { file in
            FileViewerSheet(file: file, repository: repository)
                .frame(width: 600)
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
                        // Directories first, then files, both alphabetically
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
                    files = []
                }
            }
        }
    }
}

// GitHub File Model
struct GitHubFile: Identifiable, Codable {
    let name: String
    let path: String
    let sha: String
    let size: Int?
    let url: String
    let htmlURL: String
    let gitURL: String?
    let downloadURL: String?
    let type: String
    let content: String?
    let encoding: String?

    var id: String { sha }

    enum CodingKeys: String, CodingKey {
        case name, path, sha, size, url, type, content, encoding
        case htmlURL = "html_url"
        case gitURL = "git_url"
        case downloadURL = "download_url"
    }

    var fileExtension: String {
        (name as NSString).pathExtension.lowercased()
    }

    var isImage: Bool {
        ["png", "jpg", "jpeg", "gif", "bmp", "svg", "webp"].contains(fileExtension)
    }

    var isCode: Bool {
        ["swift", "js", "ts", "py", "java", "go", "rs", "cpp", "c", "h", "m", "kt", "rb", "php"].contains(fileExtension)
    }

    var isText: Bool {
        // File extensions
        let textExtensions = ["txt", "md", "json", "xml", "yaml", "yml", "csv", "log", "conf", "config", "ini", "toml"]
        if textExtensions.contains(fileExtension) {
            return true
        }

        // Special files without extensions
        let textFiles = [".gitignore", ".gitattributes", "Dockerfile", "Makefile", "LICENSE", "README", "CHANGELOG", "dockerfile"]
        let fileName = name.lowercased()
        return textFiles.contains { fileName == $0.lowercased() || fileName.hasPrefix($0.lowercased()) }
    }

    var iconName: String {
        switch type {
        case "dir":
            return "folder.fill"
        default:
            if isImage {
                return "photo"
            } else if isCode {
                return "chevron.left.forwardslash.chevron.right"
            } else if isText {
                return "doc.text"
            } else {
                return "doc"
            }
        }
    }

    var iconColor: Color {
        switch type {
        case "dir":
            return .blue
        default:
            if isImage {
                return .green
            } else if isCode {
                return .orange
            } else if isText {
                return .purple
            } else {
                return .gray
            }
        }
    }

    var formattedSize: String {
        guard let size = size else { return "" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size))
    }
}

// File Navigation Header
struct FileNavigationHeader: View {
    let repository: Repository
    let currentPath: String
    let onPathChange: (String) -> Void

    private var pathComponents: [String] {
        if currentPath.isEmpty {
            return []
        }
        return currentPath.components(separatedBy: "/")
    }

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                // Repository name
                HStack {
                    Image(systemName: "folder.badge.gearshape")
                        .foregroundColor(NNGDesignSystem.colors.primary)

                    Text(repository.name)
                        .font(NNGDesignSystem.typography.h2)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Spacer()

                    Button {
                        if let url = URL(string: repository.htmlURL) {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(.plain)
                }

                // Breadcrumb navigation
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    Button("Root") {
                        onPathChange("")
                    }
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(currentPath.isEmpty ? NNGDesignSystem.colors.textPrimary : NNGDesignSystem.colors.primary)
                    .buttonStyle(.plain)

                    ForEach(Array(pathComponents.enumerated()), id: \.offset) { index, component in
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        Button(component) {
                            let newPath = pathComponents.prefix(index + 1).joined(separator: "/")
                            onPathChange(newPath)
                        }
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(index == pathComponents.count - 1 ? NNGDesignSystem.colors.textPrimary : NNGDesignSystem.colors.primary)
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.lg)
        .padding(.top, NNGDesignSystem.spacing.lg)
    }
}

// File Row View
struct FileRowView: View {
    let file: GitHubFile
    let onTap: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: NNGDesignSystem.spacing.lg) {
                // File icon
                Image(systemName: file.iconName)
                    .font(.title3)
                    .foregroundColor(file.iconColor)
                    .frame(width: 24)

                // File info
                VStack(alignment: .leading, spacing: 2) {
                    Text(file.name)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        .lineLimit(1)

                    if file.type != "dir" && !file.formattedSize.isEmpty {
                        Text(file.formattedSize)
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                }

                Spacer()

                // Arrow for directories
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
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

// Loading Files View
struct LoadingFilesView: View {
    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            ProgressView()
                .scaleEffect(0.8)

            Text("Loading files...")
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
        .padding(NNGDesignSystem.spacing.xl)
    }
}

// Error View
struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(NNGDesignSystem.colors.error)

            Text("Error loading files")
                .font(NNGDesignSystem.typography.h3)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Text(message)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                onRetry()
            }
            .buttonStyle(NNGPrimaryButton())
        }
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

// Upload Section Component
struct UploadSection: View {
    let currentPath: String
    let repository: Repository
    @Binding var isUploading: Bool
    @Binding var uploadProgress: Double
    @Binding var uploadStatus: String
    let onFilesUploaded: () -> Void

    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var showingFilePicker = false
    @State private var dragOver = false

    var body: some View {
        VStack(spacing: 0) {
            // Upload controls
            HStack {
                // Path indicator
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    Image(systemName: "folder")
                        .foregroundColor(NNGDesignSystem.colors.primary)

                    Text("Upload to: \(currentPath.isEmpty ? "Root" : currentPath)")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                // Upload buttons
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    Button("Choose Files") {
                        showingFilePicker = true
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .disabled(isUploading)

                    Button("New File") {
                        createNewFile()
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .disabled(isUploading)
                }
            }
            .padding(.horizontal, NNGDesignSystem.spacing.xl)
            .padding(.vertical, NNGDesignSystem.spacing.lg)

            // Upload progress
            if isUploading {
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

                    ProgressView(value: uploadProgress)
                        .progressViewStyle(LinearProgressViewStyle(tint: NNGDesignSystem.colors.primary))
                }
                .padding(.horizontal, NNGDesignSystem.spacing.xl)
                .padding(.bottom, NNGDesignSystem.spacing.lg)
            }

            // Drag and drop area
            if !isUploading {
                VStack(spacing: NNGDesignSystem.spacing.md) {
                    Image(systemName: dragOver ? "plus.circle.fill" : "plus.circle")
                        .font(.title)
                        .foregroundColor(dragOver ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textSecondary)

                    Text("Drag files here to upload")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, NNGDesignSystem.spacing.xl)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                        .strokeBorder(
                            dragOver ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.border,
                            style: StrokeStyle(lineWidth: 2, dash: [10])
                        )
                        .background(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                                .fill(dragOver ? NNGDesignSystem.colors.primary.opacity(0.05) : Color.clear)
                        )
                )
                .padding(.horizontal, NNGDesignSystem.spacing.xl)
                .onDrop(of: [.fileURL], isTargeted: $dragOver) { providers in
                    handleDroppedFiles(providers: providers)
                    return true
                }
            }

            Divider()
                .background(NNGDesignSystem.colors.border)
        }
        .background(NNGDesignSystem.colors.backgroundSecondary.opacity(0.3))
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.data],
            allowsMultipleSelection: true
        ) { result in
            handleFilePickerResult(result)
        }
    }

    private func handleFilePickerResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            uploadFiles(urls: urls)
        case .failure(let error):
            uploadStatus = "Failed to select files: \(error.localizedDescription)"
        }
    }

    private func handleDroppedFiles(providers: [NSItemProvider]) {
        var urls: [URL] = []

        let group = DispatchGroup()

        for provider in providers {
            group.enter()
            provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { (urlData, error) in
                defer { group.leave() }

                if let urlData = urlData as? Data,
                   let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                    urls.append(url)
                }
            }
        }

        group.notify(queue: .main) {
            if !urls.isEmpty {
                uploadFiles(urls: urls)
            }
        }
    }

    private func uploadFiles(urls: [URL]) {
        guard !urls.isEmpty else { return }

        isUploading = true
        uploadProgress = 0.0
        uploadStatus = "Preparing to upload \(urls.count) file(s)..."

        let totalFiles = urls.count
        var completedFiles = 0

        for (_, url) in urls.enumerated() {
            // Security check - only allow access to files the user selected
            guard url.startAccessingSecurityScopedResource() else {
                continue
            }
            defer { url.stopAccessingSecurityScopedResource() }

            do {
                let data = try Data(contentsOf: url)
                let fileName = url.lastPathComponent
                let filePath = currentPath.isEmpty ? fileName : "\(currentPath)/\(fileName)"

                uploadStatus = "Uploading \(fileName)..."

                gitHubService.uploadFile(
                    repository: repository,
                    filePath: filePath,
                    content: data,
                    message: "Upload \(fileName) via GitHub File Manager"
                ) { result in
                    DispatchQueue.main.async {
                        completedFiles += 1
                        uploadProgress = Double(completedFiles) / Double(totalFiles)

                        switch result {
                        case .success:
                            if completedFiles == totalFiles {
                                uploadStatus = "Successfully uploaded \(totalFiles) file(s)"

                                // Complete upload after short delay
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                                    isUploading = false
                                    uploadProgress = 0.0
                                    uploadStatus = ""
                                    onFilesUploaded()
                                }
                            }
                        case .failure(let error):
                            uploadStatus = "Upload failed: \(error.localizedDescription)"
                            isUploading = false
                        }
                    }
                }
            } catch {
                completedFiles += 1
                uploadProgress = Double(completedFiles) / Double(totalFiles)
                uploadStatus = "Failed to read \(url.lastPathComponent): \(error.localizedDescription)"
            }
        }
    }

    private func createNewFile() {
        // TODO: Implement new file creation dialog
        // DEBUG: print("Create new file in path: \(currentPath)")
    }
}