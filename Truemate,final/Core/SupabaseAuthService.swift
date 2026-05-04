import Foundation

#if canImport(Supabase)
import Supabase
#endif

enum SupabaseAuthError: LocalizedError {
    case missingConfiguration
    case unsupportedBuild

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Missing Supabase configuration."
        case .unsupportedBuild:
            return "Supabase SDK is not linked in this build."
        }
    }
}

final class SupabaseAuthService {
    static let shared = SupabaseAuthService()

    private static let fallbackSupabaseURL = URL(string: "https://qrnvddxyrlwqjfacpqyl.supabase.co")
    private static let fallbackSupabaseKey = "sb_publishable_Mgomc2fvPzcdON86VVSJfw_fiLN8d5-"

#if canImport(Supabase)
    private let client: SupabaseClient
#else
    private let client: Any? = nil
#endif

    private init() {
#if canImport(Supabase)
        let urlString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String
        let keyString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String

        let resolvedURL = urlString.flatMap(URL.init(string:)) ?? Self.fallbackSupabaseURL!
        let resolvedKey = (keyString?.isEmpty == false ? keyString : nil) ?? Self.fallbackSupabaseKey

        client = SupabaseClient(supabaseURL: resolvedURL, supabaseKey: resolvedKey)
#else
        client = nil
#endif
    }

#if canImport(Supabase)
    func startAuthObserver(onSessionChange: @MainActor @escaping (Bool) -> Void) {
        Task {
            for await (event, session) in client.auth.authStateChanges {
                switch event {
                case .initialSession, .signedIn:
                    await MainActor.run {
                        onSessionChange(session != nil)
                    }
                case .signedOut:
                    await MainActor.run {
                        onSessionChange(false)
                    }
                default:
                    break
                }
            }
        }
    }

    func currentUserID() async -> UUID? {
        do {
            return try await client.auth.session.user.id
        } catch {
            return client.auth.currentUser?.id
        }
    }

    func fetchUserProfile(userID: UUID) async throws -> SupabaseUserProfile {
        try await client
            .from("userprofile")
            .select()
            .eq("id", value: userID.uuidString)
            .single()
            .execute()
            .value
    }

    func upsertUserProfile(_ profile: SupabaseUserProfile) async throws {
        _ = try await client
            .from("userprofile")
            .upsert(profile, onConflict: "id")
            .execute()
    }

    func fetchUserListing(userID: UUID) async throws -> SupabaseListing? {
        let response = try await client
            .from("listings")
            .select()
            .eq("user_id", value: userID.uuidString)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()

        let decoded = try? JSONDecoder().decode([SupabaseListing].self, from: response.data)
        return decoded?.first
    }

    func upsertUserListing(_ listing: SupabaseListing) async throws {
        _ = try await client
            .from("listings")
            .upsert(listing, onConflict: "id")
            .execute()
    }

    func fetchSavedItems(userID: UUID) async throws -> [SupabaseSavedItem] {
        try await client
            .from("saved_items")
            .select()
            .eq("user_id", value: userID.uuidString)
            .execute()
            .value
    }

    func upsertSavedItem(_ item: SupabaseSavedItem) async throws {
        _ = try await client
            .from("saved_items")
            .upsert(item, onConflict: "id")
            .execute()
    }

    func deleteSavedItem(userID: UUID, itemType: String, targetID: UUID) async throws {
        _ = try await client
            .from("saved_items")
            .delete()
            .eq("user_id", value: userID.uuidString)
            .eq("item_type", value: itemType)
            .eq("target_id", value: targetID.uuidString)
            .execute()
    }

    func fetchChatRequests(userID: UUID) async throws -> [SupabaseChatRequest] {
        try await client
            .from("chat_requests")
            .select()
            .eq("sender_id", value: userID.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func fetchChatRatings(userID: UUID) async throws -> [SupabaseChatRating] {
        try await client
            .from("chat_ratings")
            .select()
            .eq("user_id", value: userID.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func fetchSeedListings() async throws -> [SupabaseSeedListing] {
        try await client
            .from("seed_listings")
            .select()
            .order("order_index", ascending: true)
            .execute()
            .value
    }

    func upsertSeedListings(_ listings: [SupabaseSeedListing]) async throws {
        _ = try await client
            .from("seed_listings")
            .upsert(listings, onConflict: "order_index")
            .execute()
    }

    func fetchSeedFlatmates() async throws -> [SupabaseSeedFlatmate] {
        try await client
            .from("seed_flatmates")
            .select()
            .order("order_index", ascending: true)
            .execute()
            .value
    }

    func upsertSeedFlatmates(_ flatmates: [SupabaseSeedFlatmate]) async throws {
        _ = try await client
            .from("seed_flatmates")
            .upsert(flatmates, onConflict: "order_index")
            .execute()
    }

    func fetchSeedQuizQuestions() async throws -> [SupabaseSeedQuizQuestion] {
        try await client
            .from("seed_quiz_questions")
            .select()
            .order("order_index", ascending: true)
            .execute()
            .value
    }

    func upsertSeedQuizQuestions(_ questions: [SupabaseSeedQuizQuestion]) async throws {
        _ = try await client
            .from("seed_quiz_questions")
            .upsert(questions, onConflict: "order_index")
            .execute()
    }

    func upsertChatRequest(_ request: SupabaseChatRequest) async throws {
        _ = try await client
            .from("chat_requests")
            .upsert(request, onConflict: "id")
            .execute()
    }

    func fetchChatRating(userID: UUID, peerName: String) async throws -> SupabaseChatRating? {
        let response = try await client
            .from("chat_ratings")
            .select()
            .eq("user_id", value: userID.uuidString)
            .eq("peer_name", value: peerName)
            .limit(1)
            .execute()

        let decoded = try? JSONDecoder().decode([SupabaseChatRating].self, from: response.data)
        return decoded?.first
    }

    func upsertChatRating(_ rating: SupabaseChatRating) async throws {
        _ = try await client
            .from("chat_ratings")
            .upsert(rating, onConflict: "id")
            .execute()
    }
#endif

    var isConfigured: Bool {
#if canImport(Supabase)
        true
#else
        false
#endif
    }

    @MainActor
    func hasActiveSession() async -> Bool {
#if canImport(Supabase)
        if client.auth.currentSession != nil {
            return true
        }
        do {
            _ = try await client.auth.session
            return true
        } catch {
            return false
        }
#else
        return false
#endif
    }

    @MainActor
    func signIn(email: String, password: String) async throws {
#if canImport(Supabase)
        _ = try await client.auth.signIn(email: email, password: password)
#else
        throw SupabaseAuthError.unsupportedBuild
#endif
    }

    @MainActor
    func signUp(name: String, email: String, password: String) async throws {
#if canImport(Supabase)
        _ = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["first_name": .string(name)]
        )
#else
        throw SupabaseAuthError.unsupportedBuild
#endif
    }

    @MainActor
    func signOut() async {
#if canImport(Supabase)
        try? await client.auth.signOut()
#endif
    }
}
