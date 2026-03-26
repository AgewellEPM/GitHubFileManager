import Foundation
import SwiftUI

// MARK: - AI Build Monitor
// Runs CLI builds, parses compiler output, and optionally pushes on success.

class AIBuildMonitor: ObservableObject {
    struct BuildError: Identifiable {
        let id = UUID()
        let file: String
        let line: Int
        let column: Int
        let severity: String // "error" | "warning"
        let message: String
    }

    struct BuildResult {
        let success: Bool
        let output: String
        let errors: [BuildError]
    }

    @Published var isRunning = false
    @Published var log: String = ""
    @Published var errors: [BuildError] = []

    // Heuristic: choose a default build command for Swift projects
    func defaultBuildCommand(at path: URL) -> [String] {
        let fm = FileManager.default
        if fm.fileExists(atPath: path.appendingPathComponent("build-app.sh").path) {
            return ["bash", "build-app.sh"]
        }
        if fm.fileExists(atPath: path.appendingPathComponent("Package.swift").path) {
            return ["swift", "build", "--configuration", "release"]
        }
        // Fallback: try xcodebuild for Xcode projects in the folder
        let projects = try? fm.contentsOfDirectory(atPath: path.path).filter { $0.hasSuffix(".xcodeproj") }
        if let p = projects?.first { return ["xcodebuild", "-project", p] }
        return ["/usr/bin/true"]
    }

    func runBuild(in workingDir: URL, custom: [String]? = nil) async -> BuildResult {
        await MainActor.run {
            self.isRunning = true
            self.log = ""
            self.errors = []
        }

        let cmd = custom ?? defaultBuildCommand(at: workingDir)
        let result = runCommand(cmd, in: workingDir)
        let parsed = parseCompilerOutput(result.output)

        let success = result.status == 0
        await MainActor.run {
            self.log = result.output
            self.errors = parsed
            self.isRunning = false
        }
        return BuildResult(success: success, output: result.output, errors: parsed)
    }

    func pushIfRequested(in workingDir: URL, branch: String, autoPush: Bool, message: String = "Automated build: passing") -> (status: Int32, output: String)? {
        guard autoPush else { return nil }
        // Stage, commit (if changes), push
        _ = runCommand(["git", "add", "."], in: workingDir)
        _ = runCommand(["git", "commit", "-m", message], in: workingDir)
        // If nothing to commit, proceed to push anyway to verify branch
        let push = runCommand(["git", "push", "origin", branch], in: workingDir)
        return push
    }

    // MARK: - Private helpers
    private func runCommand(_ command: [String], in dir: URL) -> (status: Int32, output: String) {
        let process = Process()
        process.currentDirectoryURL = dir
        process.launchPath = "/usr/bin/env"
        process.arguments = command

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        do { try process.run() } catch {
            return (127, "Failed to run command: \(command.joined(separator: " "))\n\(error.localizedDescription)")
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let output = String(data: data, encoding: .utf8) ?? ""
        return (process.terminationStatus, output)
    }

    private func parseCompilerOutput(_ text: String) -> [BuildError] {
        var results: [BuildError] = []
        let lines = text.components(separatedBy: .newlines)
        // Swift error format: /path/file.swift:line:col: error: message
        let pattern = #"(.+\.swift):(\d+):(\d+):\s+(error|warning):\s+(.+)"#
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        for line in lines {
            guard let regex = regex else { break }
            let range = NSRange(location: 0, length: line.utf16.count)
            if let match = regex.firstMatch(in: line, options: [], range: range), match.numberOfRanges == 6 {
                func group(_ i: Int) -> String {
                    let r = match.range(at: i)
                    if let swRange = Range(r, in: line) { return String(line[swRange]) }
                    return ""
                }
                let file = group(1)
                let lineNo = Int(group(2)) ?? 0
                let col = Int(group(3)) ?? 0
                let severity = group(4)
                let message = group(5)
                results.append(BuildError(file: file, line: lineNo, column: col, severity: severity, message: message))
            }
        }
        return results
    }
}

// MARK: - Build Monitor UI
struct AIBuildPanel: View {
    let repository: Repository
    @StateObject private var monitor = AIBuildMonitor()
    @State private var autoPush = false
    @State private var running = false
    @State private var workingDir: URL?

    // Build tool selection
    enum BuildTool: String, CaseIterable { case auto = "Auto", swiftpm = "SwiftPM", xcodebuild = "xcodebuild", script = "Script" }
    @State private var buildTool: BuildTool = .auto
    @State private var xcScheme: String = ""
    @State private var xcConfiguration: String = "Release"
    @State private var xcDestination: String = ""
    @State private var runTests: Bool = false
    @State private var scriptText: String = ""
    @State private var availableSchemes: [String] = []
    private static var schemeCache: [String: [String]] = [:]
    private static let defaults = UserDefaults.standard
    // Persisted per-repo
    private var repoKey: String { repository.fullName }

    private var checkedOutPath: URL? {
        let db = LibraryDatabase.shared
        return db.activeCheckouts.first(where: { $0.repositoryFullName == repository.fullName })?.localPath
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
            HStack {
                Text("AI Build & Push")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
                Spacer()
                Toggle("Auto‑push if green", isOn: $autoPush)
                    .toggleStyle(.switch)
            }

            if let dir = checkedOutPath {
                // Build tool controls
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Text("Tool:")
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        Picker("Build Tool", selection: $buildTool) {
                            ForEach(BuildTool.allCases, id: \.self) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    if buildTool == .xcodebuild {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            if availableSchemes.isEmpty {
                                TextField("Scheme (required)", text: $xcScheme)
                                    .textFieldStyle(.roundedBorder)
                            } else {
                                Picker("Scheme", selection: $xcScheme) {
                                    ForEach(availableSchemes, id: \.self) { s in
                                        Text(s).tag(s)
                                    }
                                }
                                .pickerStyle(.menu)
                                .frame(maxWidth: 220)
                            }
                            TextField("Configuration", text: $xcConfiguration)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 160)
                            Toggle("Run tests", isOn: $runTests)
                        }
                        TextField("Destination (optional, e.g. platform=macOS)", text: $xcDestination)
                            .textFieldStyle(.roundedBorder)
                    }

                    if buildTool == .script {
                        TextField("Custom script (bash)", text: $scriptText)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    Button {
                        running = true
                        Task {
                            _ = await monitor.runBuild(in: dir, custom: buildCommand(for: dir))
                            running = false
                            if monitor.errors.isEmpty {
                                _ = monitor.pushIfRequested(in: dir, branch: repository.defaultBranch, autoPush: autoPush)
                            }
                        }
                    } label: {
                        HStack { Image(systemName: "play.fill"); Text("Run Build") }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .disabled(running)

                    if running || monitor.isRunning {
                        ProgressView().scaleEffect(0.8)
                    }

                    Spacer()
                    if monitor.errors.isEmpty && !monitor.log.isEmpty {
                        Text("Build passed")
                            .foregroundColor(.green)
                    } else if !monitor.errors.isEmpty {
                        Text("\(monitor.errors.count) issues")
                            .foregroundColor(.orange)
                    }
                }

                if !monitor.errors.isEmpty {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                        Text("Errors & Warnings")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        ForEach(monitor.errors) { e in
                            VStack(alignment: .leading) {
                                HStack {
                                    Text("\(e.severity.uppercased()) in \(URL(fileURLWithPath: e.file).lastPathComponent):\(e.line):\(e.column)")
                                        .foregroundColor(e.severity == "error" ? .red : .yellow)
                                    Spacer()
                                }
                                Text(e.message)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                            .padding(6)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(6)
                        }

                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Button {
                                // Copy errors for AI assistance; user can paste into AI panel
                                let text = monitor.errors.map { "\($0.file):\($0.line):\($0.column) \($0.severity): \($0.message)" }.joined(separator: "\n")
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(text, forType: .string)
                            } label: {
                                HStack { Image(systemName: "doc.on.doc"); Text("Copy errors") }
                            }
                            .buttonStyle(NNGSecondaryButton())

                            Button {
                                // Open GitHub link to repository for context
                                if let url = URL(string: repository.htmlURL) { NSWorkspace.shared.open(url) }
                            } label: {
                                HStack { Image(systemName: "safari"); Text("Open repo") }
                            }
                            .buttonStyle(NNGSecondaryButton())

                            Button {
                                // Send errors to AI Assistant and open it
                                let header = "Please help fix these build issues for repo \(repository.fullName):\n"
                                let body = monitor.errors.map { "- \($0.file):\($0.line):\($0.column) \($0.severity): \($0.message)" }.joined(separator: "\n")
                                let prompt = header + body + "\n\nProvide step-by-step fixes and patches."
                                NotificationCenter.default.post(name: Notification.Name("AIAssistantOpen"), object: nil, userInfo: ["message": prompt])
                            } label: {
                                HStack { Image(systemName: "wand.and.stars"); Text("Ask AI to Fix") }
                            }
                            .buttonStyle(NNGPrimaryButton())
                        }
                    }
                }

                // Collapsible build log
                if !monitor.log.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Build Log")
                            .font(NNGDesignSystem.typography.bodyDefault)
                        ScrollView {
                            Text(monitor.log)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 160)
                        .background(Color.black.opacity(0.05))
                        .cornerRadius(6)
                    }
                }
            } else {
                Text("Check out this repository to enable AI Build & Push.")
                    .foregroundColor(.secondary)
            }
        }
        .padding(8)
        .background(NNGDesignSystem.colors.backgroundSecondary)
        .cornerRadius(NNGDesignSystem.radius.md)
        .onAppear {
            if buildTool == .xcodebuild, let dir = checkedOutPath {
                autoLoadSchemesIfNeeded(dir: dir)
            }
            loadPrefs()
        }
        .onChange(of: buildTool) { newVal in
            if newVal == .xcodebuild, let dir = checkedOutPath {
                autoLoadSchemesIfNeeded(dir: dir)
            }
            loadPrefs()
        }
        .onChange(of: xcScheme) { newValue in
            guard !newValue.isEmpty else { return }
            let key = repoKey
            AIBuildPanel.defaults.set(newValue, forKey: "AIBuildPanel.scheme.selected.\(key)")
        }
        .onChange(of: xcDestination) { newVal in
            let key = repoKey
            AIBuildPanel.defaults.set(newVal, forKey: "AIBuildPanel.destination.\(key)")
        }
        .onChange(of: runTests) { newVal in
            let key = repoKey
            AIBuildPanel.defaults.set(newVal, forKey: "AIBuildPanel.runtests.\(key)")
        }
    }

    private func detectXcodeContainer(at dir: URL) -> (flag: String, path: String)? {
        let fm = FileManager.default
        if let items = try? fm.contentsOfDirectory(atPath: dir.path) {
            if let ws = items.first(where: { $0.hasSuffix(".xcworkspace") }) {
                return ("-workspace", ws)
            }
            if let proj = items.first(where: { $0.hasSuffix(".xcodeproj") }) {
                return ("-project", proj)
            }
        }
        return nil
    }

    private func listXcodeSchemes(at dir: URL) -> [String] {
        var args: [String] = ["xcodebuild", "-list"]
        if let container = detectXcodeContainer(at: dir) {
            args.insert(contentsOf: [container.flag, container.path], at: 1)
        }
        let result = monitorCommand(args, in: dir)
        guard result.status == 0 else { return [] }
        let lines = result.output.components(separatedBy: .newlines)
        var schemes: [String] = []
        var inSchemes = false
        for line in lines {
            if line.trimmingCharacters(in: .whitespaces) == "Schemes:" { inSchemes = true; continue }
            if inSchemes {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty { if !schemes.isEmpty { break } else { continue } }
                if trimmed.hasSuffix(":") { break }
                // ignore headings
                if trimmed == "Targets:" || trimmed == "Build Configurations:" { break }
                schemes.append(trimmed)
            }
        }
        return schemes
    }

    private func monitorCommand(_ cmd: [String], in dir: URL) -> (status: Int32, output: String) {
        let process = Process()
        process.currentDirectoryURL = dir
        process.launchPath = "/usr/bin/env"
        process.arguments = cmd
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch {
            return (127, error.localizedDescription)
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let out = String(data: data, encoding: .utf8) ?? ""
        return (process.terminationStatus, out)
    }

    private func buildCommand(for dir: URL) -> [String]? {
        switch buildTool {
        case .auto:
            return nil
        case .swiftpm:
            return ["swift", runTests ? "test" : "build", "--configuration", xcConfiguration]
        case .xcodebuild:
            guard !xcScheme.isEmpty else { return ["xcodebuild", "-list"] }
            var cmd: [String] = ["xcodebuild"]
            if let container = detectXcodeContainer(at: dir) { cmd += [container.flag, container.path] }
            cmd += ["-scheme", xcScheme, "-configuration", xcConfiguration]
            if !xcDestination.isEmpty { cmd += ["-destination", xcDestination] }
            cmd += [runTests ? "test" : "build"]
            return cmd
        case .script:
            guard !scriptText.isEmpty else { return ["/usr/bin/true"] }
            return ["bash", "-lc", scriptText]
        }
    }

    private func autoLoadSchemesIfNeeded(dir: URL) {
        let key = repoKey
        // 1) Check in-memory cache
        if let cached = AIBuildPanel.schemeCache[key], !cached.isEmpty {
            applySchemes(cached)
            return
        }
        // 2) Check persisted cache
        if let persisted = AIBuildPanel.defaults.stringArray(forKey: "AIBuildPanel.schemes.\(key)"), !persisted.isEmpty {
            AIBuildPanel.schemeCache[key] = persisted
            applySchemes(persisted)
            return
        }
        // 3) Run xcodebuild -list
        let schemes = listXcodeSchemes(at: dir)
        self.availableSchemes = schemes
        AIBuildPanel.schemeCache[key] = schemes
        AIBuildPanel.defaults.set(schemes, forKey: "AIBuildPanel.schemes.\(key)")
        selectInitialScheme(from: schemes)
    }

    private func applySchemes(_ schemes: [String]) {
        self.availableSchemes = schemes
        selectInitialScheme(from: schemes)
    }

    private func selectInitialScheme(from schemes: [String]) {
        let key = repoKey
        if let persistedSelected = AIBuildPanel.defaults.string(forKey: "AIBuildPanel.scheme.selected.\(key)"),
           schemes.contains(persistedSelected) {
            self.xcScheme = persistedSelected
        } else if self.xcScheme.isEmpty {
            self.xcScheme = schemes.first ?? ""
        }
    }

    private func loadPrefs() {
        let key = repoKey
        if let dest = AIBuildPanel.defaults.string(forKey: "AIBuildPanel.destination.\(key)") {
            self.xcDestination = dest
        }
        if AIBuildPanel.defaults.object(forKey: "AIBuildPanel.runtests.\(key)") != nil {
            self.runTests = AIBuildPanel.defaults.bool(forKey: "AIBuildPanel.runtests.\(key)")
        }
    }
}
