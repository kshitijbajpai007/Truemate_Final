import Foundation

struct SupabaseUserProfile: Codable {
    var id: UUID
    var fullName: String
    var email: String
    var phone: String
    var age: String
    var gender: String
    var occupation: String
    var isAadhaarVerified: Bool
    var address: String
    var country: String
    var postalCode: String
    var city: String
    var quizAnswers: [String: String]
    var onboardingComplete: Bool
    var preferredFlow: String

    enum CodingKeys: String, CodingKey {
        case id
        case fullName = "full_name"
        case email
        case phone
        case age
        case gender
        case occupation
        case isAadhaarVerified = "is_aadhar_verified"
        case address
        case country
        case postalCode = "postal_code"
        case city
        case quizAnswers = "quiz_answers"
        case onboardingComplete = "onboarding_complete"
        case preferredFlow = "preferred_flow"
    }

    init(from profile: UserProfile, id: UUID) {
        self.id = id
        self.fullName = profile.fullName
        self.email = profile.email
        self.phone = profile.phone
        self.age = profile.age
        self.gender = profile.gender.rawValue
        self.occupation = profile.occupation
        self.isAadhaarVerified = profile.isAadhaarVerified
        self.address = profile.address
        self.country = profile.country
        self.postalCode = profile.postalCode
        self.city = profile.city
        self.quizAnswers = profile.quizAnswers
        self.onboardingComplete = profile.onboardingComplete
        self.preferredFlow = profile.preferredFlow
    }

    func apply(to profile: inout UserProfile) {
        profile.fullName = fullName
        profile.email = email
        profile.phone = phone
        profile.age = age
        profile.gender = UserProfile.Gender(rawValue: gender) ?? .male
        profile.occupation = occupation
        profile.isAadhaarVerified = isAadhaarVerified
        profile.address = address
        profile.country = country
        profile.postalCode = postalCode
        profile.city = city
        profile.quizAnswers = quizAnswers
        profile.onboardingComplete = onboardingComplete
        profile.preferredFlow = preferredFlow
    }
}
