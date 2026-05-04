
import Foundation
import SwiftUI

struct ListingItem: Identifiable {
    let id = UUID()
    
    var name: String
    var title: String
    var location: String
    var price: String
    var time: String
    var match: Int = 0
    var imageNames: [String] = []
    var isSaved: Bool = false
    var requestSent: Bool = false
}


struct UserRequirement {
    var state: String
    var city: String
    var budget: String
    var flatName: String
    var flatType: String
    var furnishing: String
    var description: String
    var addressLine: String
    var landmark: String
    var postalCode: String
    var imageDataList: [Data]
}


struct ListingRequirement {
    var property: String
    var state: String
    var city: String
    var budget: String
    var area: String
    var moveIn: String
}

struct Profile {
    var name: String
    var gender: String
    var flatType: String
    var lookingFor: String
    var rent: String
    var age: String
}


struct SuitabilityData {
    var percent: Int
    var matches: [String]
    var mismatches: [String]

    var percentage: Int {
        percent
    }
}




struct Flatmate: Identifiable {
    let id = UUID()
    var name: String
    var subtitle: String
    var match: Int
    var location: String
    var price: String
    var isSaved: Bool
    var requestSent: Bool

    var matchColor: Color {
        if match < 50 {
            return Color.red.opacity(0.2)
        } else if match <= 75 {
            return Color.yellow.opacity(0.3)
        } else {
            return Color.green.opacity(0.2)
        }
    }
}



struct ChatPreview: Identifiable {
    let id = UUID()
    
    var name: String
    var lastMessage: String
    var hasUnread: Bool
    
    var avatarSystemImage: String
    var avatarColor: Color
}

enum ChatRequestKind: String {
    case flatmate
    case listing
}

struct ChatRequest: Identifiable {
    let id = UUID()
    var name: String
    var kind: ChatRequestKind
    var createdAt: Date = Date()
}
struct QuizQuestion: Identifiable {
    let id = UUID()
    
    var question: String
    var options: [String]
    var key: String
}


struct ChatMessage: Identifiable {
    let id: UUID
    var text: String
    var isSent: Bool
    var time: String
}

struct ChatRating: Identifiable {
    let id: UUID
    var peerName: String
    var rating: Int
    var review: String
    var createdAt: Date = Date()
}


struct UserProfile {
    var id = UUID()
    var fullName: String = ""
    var email: String = ""
    var phone: String = ""
    var age: String = ""
    
    enum Gender: String, CaseIterable {
        case male = "Male"
        case female = "Female"
        case other = "Other"
    }
    var gender: Gender = .male
    
    var occupation: String = ""
    var avatarSystemImage: String = "person.crop.circle.fill"
    var avatarImageData: Data? = nil
    var isAadhaarVerified: Bool = false
    var address: String = ""
    var country: String = ""
    var postalCode: String = ""
    var city: String = ""
    var quizAnswers: [String: String] = [:]
    var onboardingComplete: Bool = false
    var preferredFlow: String = "listings"
}
