
import Foundation

struct Repository: Identifiable, Decodable {
    let id: Int
    let name: String
    let fullName: String
    let description: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case fullName = "full_name"
        case description
    }
}
