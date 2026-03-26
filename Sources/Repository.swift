
import Foundation

struct Repository: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
    let fullName: String
    let description: String?
    let isPrivate: Bool
    let htmlURL: String
    let language: String?
    let stargazersCount: Int
    let forksCount: Int
    let size: Int
    let createdAt: String
    let updatedAt: String
    let defaultBranch: String

    enum CodingKeys: String, CodingKey {
        case id, name, description, language, size
        case fullName = "full_name"
        case isPrivate = "private"
        case htmlURL = "html_url"
        case stargazersCount = "stargazers_count"
        case forksCount = "forks_count"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case defaultBranch = "default_branch"
    }

    // Computed properties for better UX
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size * 1024)) // GitHub API returns KB
    }

    var formattedCreatedDate: String {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: createdAt) {
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium
            dateFormatter.timeStyle = .none
            return dateFormatter.string(from: date)
        }
        return createdAt
    }

    var formattedUpdatedDate: String {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: updatedAt) {
            let relativeFormatter = RelativeDateTimeFormatter()
            relativeFormatter.unitsStyle = .abbreviated
            return relativeFormatter.localizedString(for: date, relativeTo: Date())
        }
        return updatedAt
    }

    var visibilityText: String {
        isPrivate ? "Private" : "Public"
    }

    var languageDisplay: String {
        language ?? "Unknown"
    }
}

struct GitHubCollaborator: Identifiable, Codable {
    let id: Int
    let login: String
    let avatarURL: String?
    let htmlURL: String
    let type: String
    let permissions: CollaboratorPermissions?

    enum CodingKeys: String, CodingKey {
        case id, login, type, permissions
        case avatarURL = "avatar_url"
        case htmlURL = "html_url"
    }
}

struct CollaboratorPermissions: Codable {
    let admin: Bool
    let maintain: Bool?
    let push: Bool
    let triage: Bool?
    let pull: Bool

    var displayName: String {
        if admin { return "Admin" }
        if maintain == true { return "Maintain" }
        if push { return "Write" }
        if triage == true { return "Triage" }
        if pull { return "Read" }
        return "Unknown"
    }
}
