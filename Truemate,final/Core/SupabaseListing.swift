import Foundation

struct SupabaseListing: Codable {
    var id: UUID
    var userID: UUID
    var flow: String
    var title: String
    var description: String
    var state: String
    var city: String
    var adressLine: String
    var landmark: String
    var postalCode: String
    var budget: String
    var propertyType: String
    var roomType: String
    var furnishing: String
    var moveInDate: String
    var imageURLs: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case flow
        case title
        case description
        case state
        case city
        case adressLine = "adress_line"
        case landmark
        case postalCode = "postal_code"
        case budget
        case propertyType = "property_type"
        case roomType = "room_type"
        case furnishing
        case moveInDate = "move_in_date"
        case imageURLs = "image_urls"
    }
}
