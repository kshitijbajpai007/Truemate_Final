import Foundation
import SwiftUI

@Observable
class AppDataStore {

    enum AuthAction {
        case signIn
        case signUp
    }

    var isGuestUser = false
    var shouldShowSignIn = false
    var shouldShowQuizIntro = false
    var isAuthenticated = false
    var isAuthenticating = false
    var authErrorMessage: String? = nil
    var hasLoadedProfile = false

    var listings: [ListingItem] = []
    var userRequirement: UserRequirement? = nil
    var listingRequirement: ListingRequirement? = nil
    var flatmates: [Flatmate] = []
    var chats: [ChatPreview] = []
    var outgoingChatRequests: [ChatRequest] = []
    var incomingChatRequests: [ChatRequest] = []
    var savedItemKeys: Set<String> = []
    var unlockedChatNames: Set<String> = []
    var blockedChatNames: Set<String> = []
    var quizQuestions: [QuizQuestion] = []
    var messages: [ChatMessage] = []
    var chatRatings: [ChatRating] = []
    var profile = UserProfile()
}
