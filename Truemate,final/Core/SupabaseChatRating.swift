import Foundation

struct SupabaseChatRating: Codable, Identifiable {
    let id: UUID
    var userID: UUID
    var peerName: String
    var itemType: String
    var rating: Int
    var review: String
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case peerName = "peer_name"
        case itemType = "item_type"
        case rating
        case review
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
