import SwiftUI
import Foundation

// MARK: - Local Git Commit Model

struct LocalGitCommit: Identifiable {
    let id = UUID()
    let hash: String
    let author: String
    let email: String
    let date: Date
    let message: String
    let filesChanged: Int
    let insertions: Int
    let deletions: Int
}

// MARK: - Git History View

struct GitCommitHistoryView: View {
    let repositoryPath: URL
    let repositoryName: String

    @State private var commits: [LocalGitCommit] = []
    @State private var isLoading = true
    @State private var errorMessage = ""
    @State private var selectedCommit: LocalGitCommit?
    @State private var showingCommitDetails = false
    @State private var searchText = ""
    @Environment(\.dismiss) private var dismiss

    var filteredCommits: [LocalGitCommit] {
        if searchText.isEmpty {
            return commits
        }
        return commits.filter {
            $0.message.localizedCaseInsensitiveContains(searchText) ||
            $0.author.localizedCaseInsensitiveContains(searchText) ||
            $0.hash.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.title2)
                    .foregroundColor(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Commit History")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text(repositoryName)
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Spacer()

                // Refresh button
                Button {
                    loadCommitHistory()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
                .disabled(isLoading)

                // Close button
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding()
            .background(Color.black.opacity(0.8))

            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search commits...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .foregroundColor(.white)
            }
            .padding(8)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Commit stats
            if !commits.isEmpty {
                HStack(spacing: 20) {
                    StatLabel(
                        icon: "number",
                        label: "Total Commits",
                        value: "\(commits.count)"
                    )

                    StatLabel(
                        icon: "person.2.fill",
                        label: "Contributors",
                        value: "\(uniqueAuthors)"
                    )

                    StatLabel(
                        icon: "calendar",
                        label: "Last Commit",
                        value: lastCommitTime
                    )
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            Divider()

            // Content
            if isLoading {
                Spacer()
                ProgressView("Loading commit history...")
                    .foregroundColor(.white)
                Spacer()
            } else if !errorMessage.isEmpty {
                Spacer()
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundColor(.orange)

                    Text("Error loading commits")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(errorMessage)
                        .font(.body)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)

                    Button("Try Again") {
                        loadCommitHistory()
                    }
                    .buttonStyle(BlueButtonStyle())
                }
                .padding()
                Spacer()
            } else if filteredCommits.isEmpty {
                Spacer()
                VStack(spacing: 16) {
                    Image(systemName: "clock.badge.xmark")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)

                    Text(searchText.isEmpty ? "No commits yet" : "No matching commits")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(searchText.isEmpty ? "This repository has no commit history" : "Try a different search term")
                        .font(.body)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                // Commit list
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredCommits) { commit in
                            CommitRowView(commit: commit)
                                .onTapGesture {
                                    selectedCommit = commit
                                    showingCommitDetails = true
                                }
                        }
                    }
                    .padding()
                }
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .background(Color.black)
        .onAppear {
            loadCommitHistory()
        }
        .sheet(isPresented: $showingCommitDetails) {
            if let commit = selectedCommit {
                CommitDetailView(commit: commit, repositoryPath: repositoryPath)
            }
        }
    }

    private var uniqueAuthors: Int {
        Set(commits.map { $0.author }).count
    }

    private var lastCommitTime: String {
        guard let firstCommit = commits.first else { return "N/A" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: firstCommit.date, relativeTo: Date())
    }

    private func loadCommitHistory() {
        isLoading = true
        errorMessage = ""

        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            task.currentDirectoryURL = repositoryPath
            task.arguments = [
                "log",
                "--pretty=format:%H|%an|%ae|%at|%s",
                "--numstat",
                "-n", "100" // Limit to last 100 commits for performance
            ]

            let pipe = Pipe()
            task.standardOutput = pipe
            task.standardError = pipe

            do {
                try task.run()
                task.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if task.terminationStatus == 0 {
                    parseGitLog(output)
                } else {
                    DispatchQueue.main.async {
                        self.errorMessage = "Failed to load git history. Make sure this is a git repository."
                        self.isLoading = false
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private func parseGitLog(_ output: String) {
        var parsedCommits: [LocalGitCommit] = []
        let lines = output.components(separatedBy: "\n")

        var i = 0
        while i < lines.count {
            let line = lines[i]
            if line.contains("|") {
                let parts = line.components(separatedBy: "|")
                if parts.count >= 5 {
                    let hash = String(parts[0].prefix(7))
                    let author = parts[1]
                    let email = parts[2]
                    let timestamp = TimeInterval(parts[3]) ?? 0
                    let message = parts[4]

                    // Count file changes
                    var filesChanged = 0
                    var insertions = 0
                    var deletions = 0

                    i += 1
                    while i < lines.count && !lines[i].contains("|") {
                        let statLine = lines[i].trimmingCharacters(in: .whitespaces)
                        if !statLine.isEmpty {
                            let statParts = statLine.components(separatedBy: "\t")
                            if statParts.count >= 2 {
                                filesChanged += 1
                                if let adds = Int(statParts[0]) {
                                    insertions += adds
                                }
                                if let dels = Int(statParts[1]) {
                                    deletions += dels
                                }
                            }
                        }
                        i += 1
                    }
                    i -= 1

                    let commit = LocalGitCommit(
                        hash: hash,
                        author: author,
                        email: email,
                        date: Date(timeIntervalSince1970: timestamp),
                        message: message,
                        filesChanged: filesChanged,
                        insertions: insertions,
                        deletions: deletions
                    )
                    parsedCommits.append(commit)
                }
            }
            i += 1
        }

        DispatchQueue.main.async {
            self.commits = parsedCommits
            self.isLoading = false
        }
    }
}

// MARK: - Commit Row View

struct CommitRowView: View {
    let commit: LocalGitCommit
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            // Hash indicator
            Text(commit.hash)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.blue.opacity(0.2))
                )

            VStack(alignment: .leading, spacing: 4) {
                // Message
                Text(commit.message)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)

                // Metadata
                HStack(spacing: 16) {
                    Label(commit.author, systemImage: "person")
                        .font(.caption)
                        .foregroundColor(.gray)

                    Label(formatDate(commit.date), systemImage: "calendar")
                        .font(.caption)
                        .foregroundColor(.gray)

                    if commit.filesChanged > 0 {
                        HStack(spacing: 8) {
                            Text("\(commit.filesChanged) files")
                                .font(.caption)
                                .foregroundColor(.gray)

                            if commit.insertions > 0 {
                                Text("+\(commit.insertions)")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }

                            if commit.deletions > 0 {
                                Text("-\(commit.deletions)")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                    }
                }
            }

            Spacer()

            if isHovered {
                Image(systemName: "chevron.right")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(isHovered ? 0.15 : 0.1))
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Commit Detail View

struct CommitDetailView: View {
    let commit: LocalGitCommit
    let repositoryPath: URL

    @State private var changedFiles: [String] = []
    @State private var diffContent = ""
    @State private var isLoadingDiff = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Commit Details")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text(commit.hash)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.blue)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.gray)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color.black.opacity(0.8))

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Commit info
                    VStack(alignment: .leading, spacing: 12) {
                        Text(commit.message)
                            .font(.headline)
                            .foregroundColor(.white)

                        HStack(spacing: 20) {
                            Label(commit.author, systemImage: "person.fill")
                                .foregroundColor(.gray)

                            Label(commit.email, systemImage: "envelope")
                                .foregroundColor(.gray)

                            Label(formatFullDate(commit.date), systemImage: "calendar")
                                .foregroundColor(.gray)
                        }
                        .font(.caption)

                        HStack(spacing: 20) {
                            StatBadge(
                                icon: "doc.text",
                                value: "\(commit.filesChanged)",
                                label: "Files",
                                color: .blue
                            )

                            StatBadge(
                                icon: "plus.circle",
                                value: "\(commit.insertions)",
                                label: "Additions",
                                color: .green
                            )

                            StatBadge(
                                icon: "minus.circle",
                                value: "\(commit.deletions)",
                                label: "Deletions",
                                color: .red
                            )
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)

                    // Diff content
                    if isLoadingDiff {
                        HStack {
                            ProgressView()
                            Text("Loading diff...")
                                .foregroundColor(.gray)
                        }
                        .padding()
                    } else if !diffContent.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Changes")
                                .font(.headline)
                                .foregroundColor(.white)

                            ScrollView(.horizontal, showsIndicators: true) {
                                Text(diffContent)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Color.black)
                                    .cornerRadius(8)
                            }
                        }
                        .padding()
                    }
                }
                .padding()
            }
        }
        .frame(minWidth: 700, minHeight: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            loadDiff()
        }
    }

    private func formatFullDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func loadDiff() {
        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            task.currentDirectoryURL = repositoryPath
            task.arguments = ["show", "--stat", commit.hash]

            let pipe = Pipe()
            task.standardOutput = pipe

            do {
                try task.run()
                task.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                DispatchQueue.main.async {
                    self.diffContent = output
                    self.isLoadingDiff = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.isLoadingDiff = false
                }
            }
        }
    }
}

// MARK: - Helper Views

struct StatLabel: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.blue)
            Text(label + ":")
                .foregroundColor(.gray)
            Text(value)
                .fontWeight(.semibold)
                .foregroundColor(.white)
        }
        .font(.caption)
    }
}

struct BlueButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}