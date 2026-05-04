import Foundation

struct SupabaseChatRequest: Codable {
    var id: UUID
    var senderID: UUID
    var recieverID: UUID
    var itemType: String
    var targetID: UUID
    var status: String
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case senderID = "sender_id"
        case recieverID = "reciever_id"
        case itemType = "item_type"
        case targetID = "target_id"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
