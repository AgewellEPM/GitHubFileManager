#!/usr/bin/env swift

import Foundation

let fileManager = FileManager.default
let sourcesPath = "/Users/lukekist/GitHubFileManager/Sources"

func fixMultilinePrints(from filePath: String) throws {
    let content = try String(contentsOfFile: filePath, encoding: .utf8)
    let lines = content.components(separatedBy: .newlines)

    var modifiedLines: [String] = []
    var inMultilinePrint = false
    var skipLines = false
    var modified = false

    for (index, line) in lines.enumerated() {
        let trimmedLine = line.trimmingCharacters(in: .whitespaces)

        // Check if we're starting a multi-line print comment
        if trimmedLine == "// DEBUG: print(\"\"\"" {
            inMultilinePrint = true
            skipLines = true
            modified = true
            modifiedLines.append("            // DEBUG: Multi-line print statement removed for production")
            continue
        }

        // Check if we're ending a multi-line print
        if inMultilinePrint && trimmedLine == "\"\"\")" {
            inMultilinePrint = false
            skipLines = false
            continue
        }

        // Skip lines inside multi-line print
        if skipLines {
            continue
        }

        // Add empty case statements where needed
        if trimmedLine.hasPrefix("case ") && trimmedLine.hasSuffix(":") {
            // Check if next line is a comment
            if index + 1 < lines.count {
                let nextLine = lines[index + 1].trimmingCharacters(in: .whitespaces)
                if nextLine.hasPrefix("// DEBUG: print") || nextLine.hasPrefix("//") {
                    // Check if there's no actual code after the comment
                    if index + 2 < lines.count {
                        let lineAfterComment = lines[index + 2].trimmingCharacters(in: .whitespaces)
                        if lineAfterComment.hasPrefix("case ") || lineAfterComment == "}" || lineAfterComment.hasPrefix("default:") {
                            // Need to add a break statement
                            modifiedLines.append(line)
                            modifiedLines.append(lines[index + 1])
                            modifiedLines.append("                        break")
                            modified = true
                            continue
                        }
                    }
                }
            }
        }

        modifiedLines.append(line)
    }

    if modified {
        let modifiedContent = modifiedLines.joined(separator: "\n")
        try modifiedContent.write(toFile: filePath, atomically: true, encoding: .utf8)
        print("Fixed: \(filePath)")
    }
}

func processDirectory(at path: String) throws {
    let enumerator = fileManager.enumerator(atPath: path)

    while let relativePath = enumerator?.nextObject() as? String {
        let fullPath = (path as NSString).appendingPathComponent(relativePath)

        if fullPath.hasSuffix(".swift") {
            try fixMultilinePrints(from: fullPath)
        }
    }
}

// Fix specific files with known issues
let problemFiles = [
    "/Users/lukekist/GitHubFileManager/Sources/CLIInterface.swift",
    "/Users/lukekist/GitHubFileManager/Sources/EnhancedFileBrowser.swift",
    "/Users/lukekist/GitHubFileManager/Sources/LocalOAuthServer.swift"
]

for file in problemFiles {
    if fileManager.fileExists(atPath: file) {
        do {
            try fixMultilinePrints(from: file)
        } catch {
            print("Error fixing \(file): \(error)")
        }
    }
}

print("Successfully fixed multi-line print statements")