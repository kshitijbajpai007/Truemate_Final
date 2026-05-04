import Foundation

struct SupabaseSeedListing: Codable {
    var orderIndex: Int
    var name: String
    var title: String
    var location: String
    var price: String
    var time: String
    var match: Int
    var imageNames: [String]

    enum CodingKeys: String, CodingKey {
        case orderIndex = "order_index"
        case name
        case title
        case location
        case price
        case time
        case match
        case imageNames = "image_names"
    }
}

struct SupabaseSeedFlatmate: Codable {
    var orderIndex: Int
    var name: String
    var subtitle: String
    var match: Int
    var location: String
    var price: String

    enum CodingKeys: String, CodingKey {
        case orderIndex = "order_index"
        case name
        case subtitle
        case match
        case location
        case price
    }
}

struct SupabaseSeedQuizQuestion: Codable {
    var orderIndex: Int
    var question: String
    var options: [String]
    var key: String

    enum CodingKeys: String, CodingKey {
        case orderIndex = "order_index"
        case question
        case options
        case key
    }
}
