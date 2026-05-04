import Foundation

struct SupabaseSavedItem: Codable {
    var id: UUID
    var userID: UUID
    var itemType: String
    var targetID: UUID
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case itemType = "item_type"
        case targetID = "target_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
