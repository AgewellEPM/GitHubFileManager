#!/usr/bin/env swift

import Foundation

let fileManager = FileManager.default
let sourcesPath = "/Users/lukekist/GitHubFileManager/Sources"

func removeDebugPrints(from filePath: String) throws {
    let content = try String(contentsOfFile: filePath, encoding: .utf8)
    let lines = content.components(separatedBy: .newlines)

    var modifiedLines: [String] = []
    var modified = false

    for line in lines {
        let trimmedLine = line.trimmingCharacters(in: .whitespaces)

        // Skip lines that are print statements
        if trimmedLine.hasPrefix("print(") {
            modified = true
            // Add a comment instead of removing completely to preserve line numbers
            modifiedLines.append(line.replacingOccurrences(of: "print(", with: "// DEBUG: print("))
        } else {
            modifiedLines.append(line)
        }
    }

    if modified {
        let modifiedContent = modifiedLines.joined(separator: "\n")
        try modifiedContent.write(toFile: filePath, atomically: true, encoding: .utf8)
        print("Modified: \(filePath)")
    }
}

func processDirectory(at path: String) throws {
    let enumerator = fileManager.enumerator(atPath: path)

    while let relativePath = enumerator?.nextObject() as? String {
        let fullPath = (path as NSString).appendingPathComponent(relativePath)

        if fullPath.hasSuffix(".swift") {
            try removeDebugPrints(from: fullPath)
        }
    }
}

do {
    try processDirectory(at: sourcesPath)
    print("Successfully processed all Swift files")
} catch {
    print("Error: \(error)")
    exit(1)
}