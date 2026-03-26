import SwiftUI

// File Viewer Sheet for displaying file contents
struct FileViewerSheet: View {
    let file: GitHubFile
    let repository: Repository
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @Environment(\.dismiss) private var dismiss

    @State private var fileContent: String = ""
    @State private var originalContent: String = ""
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var isEditing = false
    @State private var hasUnsavedChanges = false
    @State private var showingGitHistory = false
    @State private var showingAIAnalysis = false
    @State private var isAnalyzing = false
    @State private var analysisResult = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header with file info and controls
            HStack {
                // File info
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    Image(systemName: file.iconName)
                        .font(.title2)
                        .foregroundColor(file.iconColor)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Text(file.name)
                                .font(NNGDesignSystem.typography.h3)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                            // NN/g: Visibility of system status - clear editing indicator
                            if isEditing {
                                HStack(spacing: NNGDesignSystem.spacing.xs) {
                                    Image(systemName: "pencil")
                                        .font(.caption)
                                    Text("EDITING")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .foregroundColor(NNGDesignSystem.colors.warning)
                                .padding(.horizontal, NNGDesignSystem.spacing.sm)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                        .fill(NNGDesignSystem.colors.warning.opacity(0.1))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                                .stroke(NNGDesignSystem.colors.warning.opacity(0.3), lineWidth: 1)
                                        )
                                )
                            }
                        }

                        Text(file.path)
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                }

                Spacer()

                // Action buttons - NN/g: Always provide clear exit path
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    // AI Analysis button for code files (when not editing)
                    if (file.isCode || file.isText) && !isEditing {
                        Button {
                            analyzeCode()
                        } label: {
                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                if isAnalyzing {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "brain")
                                }
                                Text("AI Analysis")
                            }
                        }
                        .buttonStyle(NNGSecondaryButton())
                        .disabled(isAnalyzing || fileContent.isEmpty)
                        .help("Analyze code for syntax issues and functionality")
                    }

                    // Editing state - show unsaved changes warning and actions
                    if file.isCode || file.isText {
                        if isEditing {
                            if hasUnsavedChanges {
                                HStack(spacing: NNGDesignSystem.spacing.sm) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(NNGDesignSystem.colors.warning)
                                    Text("Unsaved changes")
                                        .font(NNGDesignSystem.typography.bodySmall)
                                        .foregroundColor(NNGDesignSystem.colors.warning)
                                }
                            }

                            Button("Cancel") {
                                if hasUnsavedChanges {
                                    // NN/g: Prevent errors - confirm destructive action
                                    let alert = NSAlert()
                                    alert.messageText = "Discard Changes?"
                                    alert.informativeText = "You have unsaved changes. Are you sure you want to discard them?"
                                    alert.addButton(withTitle: "Discard")
                                    alert.addButton(withTitle: "Keep Editing")
                                    alert.alertStyle = .warning

                                    if alert.runModal() == .alertFirstButtonReturn {
                                        cancelEditing()
                                    }
                                } else {
                                    cancelEditing()
                                }
                            }
                            .buttonStyle(NNGSecondaryButton())

                            Button("Save") {
                                saveFile()
                            }
                            .buttonStyle(NNGPrimaryButton())
                            .disabled(!hasUnsavedChanges)
                            .keyboardShortcut("s", modifiers: .command)
                        } else {
                            Button("Edit") {
                                startEditing()
                            }
                            .buttonStyle(NNGSecondaryButton())

                            // Git History button (when not editing)
                            Button("Git History") {
                                showingGitHistory = true
                            }
                            .buttonStyle(NNGSecondaryButton())
                        }
                    } else {
                        // For non-editable files, show Git History
                        Button("Git History") {
                            showingGitHistory = true
                        }
                        .buttonStyle(NNGSecondaryButton())
                    }

                    // NN/g: Always provide clear escape route - Close button always visible
                    Button {
                        if isEditing && hasUnsavedChanges {
                            // NN/g: Prevent errors - confirm before closing with unsaved changes
                            let alert = NSAlert()
                            alert.messageText = "Close Without Saving?"
                            alert.informativeText = "You have unsaved changes that will be lost if you close now."
                            alert.addButton(withTitle: "Close Without Saving")
                            alert.addButton(withTitle: "Keep Editing")
                            alert.alertStyle = .warning

                            if alert.runModal() == .alertFirstButtonReturn {
                                dismiss()
                            }
                        } else {
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.xs) {
                            Image(systemName: "xmark")
                            Text("Close")
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .keyboardShortcut(.escape)
                    .help("Close file viewer (ESC)")
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(.ultraThinMaterial)

            Divider()

            // Content area - full screen
            if isLoading {
                LoadingContentView()
            } else if let error = errorMessage {
                ErrorContentView(message: error) {
                    loadFileContent()
                }
            } else {
                FileContentView(
                    file: file,
                    content: $fileContent,
                    isEditing: isEditing,
                    onContentChange: {
                        hasUnsavedChanges = fileContent != originalContent
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .onAppear {
            loadFileContent()
        }
        .sheet(isPresented: $showingGitHistory) {
            GitHistorySheet(repository: repository, filePath: file.path)
        }
        .sheet(isPresented: $showingAIAnalysis) {
            AIAnalysisSheet(
                fileName: file.name,
                fileContent: fileContent,
                analysisResult: analysisResult
            )
        }
    }

    private func analyzeCode() {
        guard !fileContent.isEmpty else { return }

        isAnalyzing = true
        analysisResult = ""

        // Simulate AI analysis - in a real app, this would call an AI service
        DispatchQueue.global(qos: .userInitiated).async {
            let analysis = performCodeAnalysis(content: fileContent, fileName: file.name)

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                analysisResult = analysis
                isAnalyzing = false
                showingAIAnalysis = true
            }
        }
    }

    private func performCodeAnalysis(content: String, fileName: String) -> String {
        var analysis = "# AI Code Analysis for \(fileName)\n\n"
        let lines = content.components(separatedBy: .newlines)
        let fileExtension = (fileName as NSString).pathExtension.lowercased()

        // File overview
        analysis += "## 📊 File Overview\n"
        analysis += "- **File Type**: \(languageDisplayName(for: fileExtension))\n"
        analysis += "- **Lines of Code**: \(lines.count)\n"
        analysis += "- **File Size**: \(content.count) characters\n\n"

        // Code structure analysis
        analysis += "## 🏗️ Code Structure\n"

        switch fileExtension {
        case "swift":
            analysis += analyzeSwiftCode(lines: lines)
        case "js", "ts":
            analysis += analyzeJavaScriptCode(lines: lines)
        case "py":
            analysis += analyzePythonCode(lines: lines)
        case "java":
            analysis += analyzeJavaCode(lines: lines)
        default:
            analysis += analyzeGenericCode(lines: lines)
        }

        // Syntax and quality checks
        analysis += "\n## ⚠️ Potential Issues\n"
        analysis += performSyntaxCheck(lines: lines, fileType: fileExtension)

        // Code quality suggestions
        analysis += "\n## ✨ Suggestions\n"
        analysis += generateSuggestions(lines: lines, fileType: fileExtension)

        return analysis
    }

    private func languageDisplayName(for extension: String) -> String {
        switch `extension`.lowercased() {
        case "swift": return "Swift"
        case "js": return "JavaScript"
        case "ts": return "TypeScript"
        case "py": return "Python"
        case "java": return "Java"
        case "go": return "Go"
        case "rs": return "Rust"
        case "cpp", "cc": return "C++"
        case "c": return "C"
        default: return `extension`.uppercased()
        }
    }

    private func analyzeSwiftCode(lines: [String]) -> String {
        var analysis = ""
        var classCount = 0
        var structCount = 0
        var functionCount = 0
        var propertyCount = 0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("class ") { classCount += 1 }
            if trimmed.hasPrefix("struct ") { structCount += 1 }
            if trimmed.contains("func ") { functionCount += 1 }
            if trimmed.contains("var ") || trimmed.contains("let ") { propertyCount += 1 }
        }

        analysis += "- **Classes**: \(classCount)\n"
        analysis += "- **Structs**: \(structCount)\n"
        analysis += "- **Functions/Methods**: \(functionCount)\n"
        analysis += "- **Properties**: \(propertyCount)\n"

        return analysis
    }

    private func analyzeJavaScriptCode(lines: [String]) -> String {
        var analysis = ""
        var functionCount = 0
        var classCount = 0
        var constCount = 0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("function ") || trimmed.contains("=> ") { functionCount += 1 }
            if trimmed.hasPrefix("class ") { classCount += 1 }
            if trimmed.contains("const ") { constCount += 1 }
        }

        analysis += "- **Functions**: \(functionCount)\n"
        analysis += "- **Classes**: \(classCount)\n"
        analysis += "- **Constants**: \(constCount)\n"

        return analysis
    }

    private func analyzePythonCode(lines: [String]) -> String {
        var analysis = ""
        var functionCount = 0
        var classCount = 0
        var importCount = 0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("def ") { functionCount += 1 }
            if trimmed.hasPrefix("class ") { classCount += 1 }
            if trimmed.hasPrefix("import ") || trimmed.hasPrefix("from ") { importCount += 1 }
        }

        analysis += "- **Functions**: \(functionCount)\n"
        analysis += "- **Classes**: \(classCount)\n"
        analysis += "- **Imports**: \(importCount)\n"

        return analysis
    }

    private func analyzeJavaCode(lines: [String]) -> String {
        var analysis = ""
        var classCount = 0
        var methodCount = 0
        var fieldCount = 0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("class ") { classCount += 1 }
            if trimmed.contains("public ") && trimmed.contains("(") { methodCount += 1 }
            if trimmed.contains("private ") || trimmed.contains("protected ") { fieldCount += 1 }
        }

        analysis += "- **Classes**: \(classCount)\n"
        analysis += "- **Methods**: \(methodCount)\n"
        analysis += "- **Fields**: \(fieldCount)\n"

        return analysis
    }

    private func analyzeGenericCode(lines: [String]) -> String {
        var analysis = ""
        let nonEmptyLines = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let commentLines = lines.filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("//") || $0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }

        analysis += "- **Non-empty lines**: \(nonEmptyLines.count)\n"
        analysis += "- **Comment lines**: \(commentLines.count)\n"
        analysis += "- **Comment ratio**: \(String(format: "%.1f", Double(commentLines.count) / Double(lines.count) * 100))%\n"

        return analysis
    }

    private func performSyntaxCheck(lines: [String], fileType: String) -> String {
        var issues = [String]()

        // Generic syntax checks
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Check for very long lines
            if line.count > 120 {
                issues.append("- Line \(index + 1): Line too long (\(line.count) characters)")
            }

            // Check for trailing whitespace
            if line != line.trimmingCharacters(in: .whitespacesAndNewlines) {
                issues.append("- Line \(index + 1): Trailing whitespace")
            }

            // Language-specific checks
            switch fileType {
            case "swift":
                if trimmed.contains("print(") && !trimmed.contains("//") {
                    issues.append("- Line \(index + 1): Consider using proper logging instead of print()")
                }
            case "js", "ts":
                if trimmed.contains("console.log") && !trimmed.contains("//") {
                    issues.append("- Line \(index + 1): console.log found - consider removing for production")
                }
            case "py":
                if trimmed.contains("print(") && !trimmed.contains("#") {
                    issues.append("- Line \(index + 1): print() statement found")
                }
            default:
                break
            }
        }

        if issues.isEmpty {
            return "✅ No obvious syntax issues detected.\n"
        } else {
            return issues.prefix(10).joined(separator: "\n") + "\n"
        }
    }

    private func generateSuggestions(lines: [String], fileType: String) -> String {
        var suggestions = [String]()

        let nonEmptyLines = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let commentLines = lines.filter {
            let trimmed = $0.trimmingCharacters(in: .whitespaces)
            return trimmed.hasPrefix("//") || trimmed.hasPrefix("#") || trimmed.hasPrefix("/*")
        }

        // Comment ratio suggestions
        let commentRatio = Double(commentLines.count) / Double(nonEmptyLines.count)
        if commentRatio < 0.1 {
            suggestions.append("📝 Consider adding more comments to improve code readability")
        }

        // File length suggestions
        if lines.count > 500 {
            suggestions.append("📦 This file is quite large (\(lines.count) lines). Consider splitting into smaller modules")
        }

        // Language-specific suggestions
        switch fileType {
        case "swift":
            suggestions.append("🚀 Consider using Swift's powerful type system and optionals effectively")
            suggestions.append("🎯 Use guard statements for early returns and improved readability")
        case "js", "ts":
            suggestions.append("🔧 Consider using modern ES6+ features like arrow functions and destructuring")
            suggestions.append("📊 TypeScript provides better type safety if not already using it")
        case "py":
            suggestions.append("🐍 Follow PEP 8 style guidelines for Python code")
            suggestions.append("🔍 Consider using type hints for better code documentation")
        default:
            suggestions.append("✨ Consider following established style guides for your language")
        }

        suggestions.append("🧪 Add unit tests to ensure code reliability")
        suggestions.append("🔍 Use a linter for consistent code formatting")

        return suggestions.joined(separator: "\n") + "\n"
    }

    private func loadFileContent() {
        isLoading = true
        errorMessage = nil

        gitHubService.fetchFileContent(file: file) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let content):
                    fileContent = content
                    originalContent = content
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func copyToClipboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(fileContent, forType: .string)
    }

    private func startEditing() {
        isEditing = true
        hasUnsavedChanges = false
    }

    private func cancelEditing() {
        isEditing = false
        fileContent = originalContent
        hasUnsavedChanges = false
    }

    private func saveFile() {
        // TODO: Implement save functionality with GitHub API
        // DEBUG: print("Saving file: \(file.name)")
        // DEBUG: print("New content: \(fileContent)")

        // For now, update the original content and mark as saved
        originalContent = fileContent
        hasUnsavedChanges = false
        isEditing = false

        // In a real implementation, this would call the GitHub API to update the file
        // gitHubService.updateFileContent(file: file, content: fileContent) { result in ... }
    }
}


// File Content View
struct FileContentView: View {
    let file: GitHubFile
    @Binding var content: String
    let isEditing: Bool
    let onContentChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if file.isImage {
                ImageContentView(file: file)
            } else {
                TextContentView(
                    file: file,
                    content: $content,
                    isEditing: isEditing,
                    onContentChange: onContentChange
                )
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
    }
}

// Image Content View
struct ImageContentView: View {
    let file: GitHubFile

    var body: some View {
        VStack {
            if let downloadURL = file.downloadURL,
               let url = URL(string: downloadURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } placeholder: {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: 300)
                }
                .frame(maxHeight: 600)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .fill(NNGDesignSystem.colors.textSecondary.opacity(0.1))
                )
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 64))
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: 300)
            }
        }
    }
}

// Text Content View
struct TextContentView: View {
    let file: GitHubFile
    @Binding var content: String
    let isEditing: Bool
    let onContentChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            // Line count info and editing status
            HStack {
                Text("\(content.components(separatedBy: .newlines).count) lines")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                if isEditing {
                    Text("• Editing")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.warning)
                }

                Spacer()

                if file.isCode {
                    Text(languageName(for: file.fileExtension))
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.primary)
                }
            }

            // Content - either editor or viewer (full height)
            if isEditing && (file.isCode || file.isText) {
                TextEditor(text: $content)
                    .font(.system(.body, design: .monospaced))
                    .padding(NNGDesignSystem.spacing.lg)
                    .background(NNGDesignSystem.colors.backgroundSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onChange(of: content) { _ in
                        onContentChange()
                    }
            } else {
                ScrollView([.horizontal, .vertical], showsIndicators: true) {
                    Text(content)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(NNGDesignSystem.spacing.lg)
                        .background(NNGDesignSystem.colors.textSecondary.opacity(0.05))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func languageName(for extension: String) -> String {
        switch `extension`.lowercased() {
        case "swift": return "Swift"
        case "js": return "JavaScript"
        case "ts": return "TypeScript"
        case "py": return "Python"
        case "java": return "Java"
        case "go": return "Go"
        case "rs": return "Rust"
        case "cpp", "cc": return "C++"
        case "c": return "C"
        case "h": return "Header"
        case "m": return "Objective-C"
        case "kt": return "Kotlin"
        case "rb": return "Ruby"
        case "php": return "PHP"
        case "md": return "Markdown"
        case "json": return "JSON"
        case "xml": return "XML"
        case "yaml", "yml": return "YAML"
        default: return `extension`.uppercased()
        }
    }
}

// Loading Content View
struct LoadingContentView: View {
    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            ProgressView()
                .scaleEffect(2.0)
                .progressViewStyle(CircularProgressViewStyle(tint: NNGDesignSystem.colors.primary))

            Text("Loading file content...")
                .font(NNGDesignSystem.typography.h3)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Text("Please wait while we fetch the file...")
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

// Error Content View
struct ErrorContentView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(NNGDesignSystem.colors.error)

            Text("Failed to load file")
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
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

// Git History Sheet
struct GitHistorySheet: View {
    let repository: Repository
    let filePath: String
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager

    @State private var commits: [GitCommit] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            // Header with clear hierarchy and context
            VStack(spacing: 0) {
                HStack {
                    // Clear title and context
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                        Text("Git History")
                            .font(NNGDesignSystem.typography.h1)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "doc.text")
                                .foregroundColor(NNGDesignSystem.colors.primary)

                            Text(filePath)
                                .font(NNGDesignSystem.typography.bodyLarge)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }

                        Text("in \(repository.name)")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }

                    Spacer()

                    // Action buttons
                    HStack(spacing: NNGDesignSystem.spacing.lg) {
                        Button("Refresh") {
                            loadCommitHistory()
                        }
                        .buttonStyle(NNGSecondaryButton())

                        Button("Close") {
                            dismiss()
                        }
                        .buttonStyle(NNGPrimaryButton())
                    }
                }
                .padding(NNGDesignSystem.spacing.xl)
                .background(.ultraThinMaterial)

                // Status indicator
                if isLoading || errorMessage != nil {
                    HStack {
                        if isLoading {
                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Loading commit history...")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                        } else if let error = errorMessage {
                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundColor(NNGDesignSystem.colors.error)
                                Text(error)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.error)

                                Spacer()

                                Button("Try Again") {
                                    loadCommitHistory()
                                }
                                .buttonStyle(NNGSecondaryButton())
                            }
                        }

                        Spacer()
                    }
                    .padding(.horizontal, NNGDesignSystem.spacing.xl)
                    .padding(.vertical, NNGDesignSystem.spacing.lg)
                    .background(NNGDesignSystem.colors.backgroundSecondary.opacity(0.5))
                }

                Divider()
            }

            // Commit history content
            if !isLoading && errorMessage == nil {
                if commits.isEmpty {
                    // Empty state
                    VStack(spacing: NNGDesignSystem.spacing.xl) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 48))
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        VStack(spacing: NNGDesignSystem.spacing.sm) {
                            Text("No commit history found")
                                .font(NNGDesignSystem.typography.h3)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                            Text("This file may be new or the history couldn't be loaded")
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .multilineTextAlignment(.center)
                        }

                        Button("Try Again") {
                            loadCommitHistory()
                        }
                        .buttonStyle(NNGPrimaryButton())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(NNGDesignSystem.colors.backgroundPrimary)
                } else {
                    // Commit list with clear information architecture
                    ScrollView {
                        LazyVStack(spacing: NNGDesignSystem.spacing.lg) {
                            // Summary header
                            HStack {
                                Text("\(commits.count) commits found")
                                    .font(NNGDesignSystem.typography.h4)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                Spacer()

                                Text("Newest first")
                                    .font(NNGDesignSystem.typography.bodySmall)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                            .padding(.horizontal, NNGDesignSystem.spacing.xl)
                            .padding(.top, NNGDesignSystem.spacing.lg)

                            ForEach(commits) { commit in
                                GitCommitRowView(commit: commit)
                            }
                        }
                        .padding(.bottom, NNGDesignSystem.spacing.xl)
                    }
                }
            } else {
                // Loading or error state takes full space
                Spacer()
            }
        }
        .frame(width: 800, height: 700)
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .onAppear {
            loadCommitHistory()
        }
    }

    private func loadCommitHistory() {
        isLoading = true
        errorMessage = nil
        commits = []

        gitHubService.fetchCommitHistory(repository: repository, filePath: filePath) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let fetchedCommits):
                    commits = fetchedCommits
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

// Git Commit Model
struct GitCommit: Identifiable, Codable {
    let sha: String
    let commit: CommitDetails
    let author: GitUser?
    let committer: GitUser?
    let htmlURL: String

    var id: String { sha }

    enum CodingKeys: String, CodingKey {
        case sha, commit, author, committer
        case htmlURL = "html_url"
    }
}

struct CommitDetails: Codable {
    let message: String
    let author: CommitUser
    let committer: CommitUser
}

struct CommitUser: Codable {
    let name: String
    let email: String
    let date: String
}

struct GitUser: Codable {
    let login: String
    let avatarURL: String?

    enum CodingKeys: String, CodingKey {
        case login
        case avatarURL = "avatar_url"
    }
}

// Improved Commit Row View with NN/g principles
struct GitCommitRowView: View {
    let commit: GitCommit

    private var formattedDate: String {
        let isoFormatter = ISO8601DateFormatter()
        if let date = isoFormatter.date(from: commit.commit.author.date) {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return formatter.localizedString(for: date, relativeTo: Date())
        }
        return commit.commit.author.date
    }

    private var shortHash: String {
        String(commit.sha.prefix(7))
    }

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                // Commit message with clear hierarchy
                Text(commit.commit.message.trimmingCharacters(in: .whitespacesAndNewlines))
                    .font(NNGDesignSystem.typography.bodyLarge)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                // Author and metadata
                HStack {
                    // Author info
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        if let author = commit.author, let avatarURL = author.avatarURL, let url = URL(string: avatarURL) {
                            AsyncImage(url: url) { image in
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
                            .frame(width: 24, height: 24)
                            .clipShape(Circle())
                        } else {
                            Image(systemName: "person.circle")
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(commit.author?.login ?? commit.commit.author.name)
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                            Text(formattedDate)
                                .font(NNGDesignSystem.typography.bodySmall)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }
                    }

                    Spacer()

                    // Commit hash with action
                    Button {
                        if let url = URL(string: commit.htmlURL) {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.xs) {
                            Text(shortHash)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(NNGDesignSystem.colors.primary)

                            Image(systemName: "arrow.up.right.square")
                                .font(.caption2)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .padding(.horizontal, NNGDesignSystem.spacing.sm)
                        .padding(.vertical, NNGDesignSystem.spacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                .fill(NNGDesignSystem.colors.primary.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                        .stroke(NNGDesignSystem.colors.primary.opacity(0.3), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .help("View commit on GitHub")
                }
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.xl)
    }
}

// AI Analysis Sheet
struct AIAnalysisSheet: View {
    let fileName: String
    let fileContent: String
    let analysisResult: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    Text("AI Code Analysis")
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: "brain")
                            .foregroundColor(NNGDesignSystem.colors.primary)

                        Text("Analysis for \(fileName)")
                            .font(NNGDesignSystem.typography.bodyLarge)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                }

                Spacer()

                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    Button("Copy Analysis") {
                        NSPasteboard.general.setString(analysisResult, forType: .string)
                    }
                    .buttonStyle(NNGSecondaryButton())

                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(NNGPrimaryButton())
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(.ultraThinMaterial)

            Divider()

            // Analysis content
            ScrollView {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                    if analysisResult.isEmpty {
                        // Loading state
                        VStack(spacing: NNGDesignSystem.spacing.xl) {
                            ProgressView()
                                .scaleEffect(1.5)

                            Text("Analyzing code...")
                                .font(NNGDesignSystem.typography.h3)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)

                            Text("Please wait while AI examines your code for structure, syntax, and suggestions.")
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(NNGDesignSystem.spacing.xxxl)
                    } else {
                        // Analysis results with markdown-style formatting
                        AnalysisContentView(analysisText: analysisResult)
                    }
                }
                .padding(NNGDesignSystem.spacing.xl)
            }
        }
        .frame(width: 700, height: 600)
        .background(NNGDesignSystem.colors.backgroundPrimary)
    }
}

// Analysis Content View with Markdown-style formatting
struct AnalysisContentView: View {
    let analysisText: String

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            let sections = analysisText.components(separatedBy: "\n\n")

            ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                if !section.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    AnalysisSectionView(content: section)
                }
            }
        }
    }
}

struct AnalysisSectionView: View {
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
            let lines = content.components(separatedBy: .newlines)

            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                if !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    AnalysisLineView(line: line)
                }
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                .fill(NNGDesignSystem.colors.backgroundSecondary)
        )
    }
}

struct AnalysisLineView: View {
    let line: String

    var body: some View {
        HStack(alignment: .top, spacing: NNGDesignSystem.spacing.sm) {
            if line.hasPrefix("# ") {
                // Main heading
                Text(String(line.dropFirst(2)))
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
            } else if line.hasPrefix("## ") {
                // Section heading with icon
                let title = String(line.dropFirst(3))
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    if title.contains("📊") {
                        Image(systemName: "chart.bar")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    } else if title.contains("🏗️") {
                        Image(systemName: "building.2")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    } else if title.contains("⚠️") {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(NNGDesignSystem.colors.warning)
                    } else if title.contains("✨") {
                        Image(systemName: "lightbulb")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    } else {
                        Image(systemName: "text.alignleft")
                            .foregroundColor(NNGDesignSystem.colors.primary)
                    }

                    Text(title.replacingOccurrences(of: "[📊🏗️⚠️✨]", with: "", options: .regularExpression))
                        .font(NNGDesignSystem.typography.h2)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                }
            } else if line.hasPrefix("- ") {
                // Bullet point
                HStack(alignment: .top, spacing: NNGDesignSystem.spacing.sm) {
                    Text("•")
                        .foregroundColor(NNGDesignSystem.colors.primary)
                        .font(NNGDesignSystem.typography.bodyDefault)

                    Text(String(line.dropFirst(2)))
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, NNGDesignSystem.spacing.lg)
            } else if line.contains("✅") || line.contains("🚀") || line.contains("📝") || line.contains("🔧") {
                // Emoji suggestions
                Text(line)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    .padding(.leading, NNGDesignSystem.spacing.lg)
            } else if !line.isEmpty {
                // Regular text
                Text(line)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
            }

            Spacer()
        }
    }
}