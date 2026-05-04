import Foundation
import SwiftUI

extension AppDataStore {

    @MainActor
    func bootstrapRemoteAppState() async {
#if canImport(Supabase)
        await loadSeedCatalogFromSupabase()
        if await SupabaseAuthService.shared.hasActiveSession() {
            isGuestUser = false
            resetAccountScopedState()
            await loadProfileFromSupabase()
            await loadListingFromSupabase()
            await loadSavedItemsFromSupabase()
            await loadChatRequestsFromSupabase()
            await loadChatRatingsFromSupabase()
            if profile.fullName.isEmpty, profile.email.isEmpty {
                profile.fullName = "Signed In User"
            }
            isAuthenticated = true
        }

        SupabaseAuthService.shared.startAuthObserver { [weak self] isAuthenticated in
            Task { @MainActor in
                if isAuthenticated {
                    self?.isGuestUser = false
                    self?.resetAccountScopedState()
                    await self?.loadProfileFromSupabase()
                    await self?.loadListingFromSupabase()
                    await self?.loadSavedItemsFromSupabase()
                    await self?.loadChatRequestsFromSupabase()
                    await self?.loadChatRatingsFromSupabase()
                    self?.isAuthenticated = true
                } else {
                    self?.isAuthenticated = false
                    self?.isGuestUser = false
                    self?.resetProfile()
                }
            }
        }
#endif
    }

    @MainActor
    func authenticate(action: AuthAction, name: String? = nil, email: String, password: String) async -> Bool {
        isAuthenticating = true
        authErrorMessage = nil
        defer { isAuthenticating = false }

        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            authErrorMessage = "Enter an email address."
            return false
        }

        guard !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            authErrorMessage = "Enter a password."
            return false
        }

        do {
            switch action {
            case .signIn:
                try await SupabaseAuthService.shared.signIn(email: trimmedEmail, password: password)
                resetAccountScopedState()
                await loadProfileFromSupabase()
                await loadListingFromSupabase()
                await loadSavedItemsFromSupabase()
                await loadChatRequestsFromSupabase()
                await loadChatRatingsFromSupabase()
                profile.email = profile.email.isEmpty ? trimmedEmail : profile.email
                if profile.fullName.isEmpty {
                    profile.fullName = trimmedEmail.components(separatedBy: "@").first?.capitalized ?? trimmedEmail
                }
            case .signUp:
                let trimmedName = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedName.isEmpty else {
                    authErrorMessage = "Enter your name."
                    return false
                }
                try await SupabaseAuthService.shared.signUp(name: trimmedName, email: trimmedEmail, password: password)
                guard await SupabaseAuthService.shared.hasActiveSession() else {
                    authErrorMessage = "Check your email to confirm your account, then sign in."
                    return false
                }
                profile.fullName = trimmedName
                profile.email = trimmedEmail
                profile.onboardingComplete = false
                profile.preferredFlow = "listings"
                await saveProfileToSupabase()
            }
        } catch {
            authErrorMessage = error.localizedDescription
            return false
        }

        isGuestUser = false
        isAuthenticated = true
        return true
    }

    func signOut() {
        Task {
            await SupabaseAuthService.shared.signOut()
            await MainActor.run {
                isAuthenticated = false
                isGuestUser = false
                hasLoadedProfile = false
                resetProfile()
            }
        }
    }

    @MainActor
    func syncProfileToSupabase() async {
        await saveProfileToSupabase()
    }

    @MainActor
    func syncListingToSupabase() async {
        await saveListingToSupabase()
    }

    @MainActor
    func loadProfileFromSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        let fallbackProfile = profile
        do {
            let record = try await SupabaseAuthService.shared.fetchUserProfile(userID: userID)
            profile = fallbackProfile
            record.apply(to: &profile)
            hasLoadedProfile = true
        } catch {
            profile = fallbackProfile
            authErrorMessage = error.localizedDescription
            hasLoadedProfile = true
        }
#endif
    }

    @MainActor
    func saveProfileToSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        do {
            let existingProfile = try? await SupabaseAuthService.shared.fetchUserProfile(userID: userID)
            var workingProfile = profile
            if workingProfile.quizAnswers.isEmpty {
                workingProfile.quizAnswers = existingProfile?.quizAnswers ?? [:]
            }
            let record = SupabaseUserProfile(from: workingProfile, id: userID)
            try await SupabaseAuthService.shared.upsertUserProfile(record)
            hasLoadedProfile = true
        } catch {
            authErrorMessage = error.localizedDescription
            hasLoadedProfile = true
        }
#endif
    }

    var shouldSkipOnboarding: Bool {
        profile.onboardingComplete
    }

    var authenticatedStartupStage: AppStage {
        shouldSkipOnboarding ? .main(preferredAppFlow) : .onboarding
    }

    var preferredAppFlow: AppFlow {
        switch profile.preferredFlow {
        case "flatmates":
            return .flatmates
        case "listings":
            return .listings
        default:
            return .listings
        }
    }

    func savePreferredAppFlow(_ flow: AppFlow) {
        profile.preferredFlow = (flow == .flatmates) ? "flatmates" : "listings"
    }

    func markOnboardingComplete() {
        profile.onboardingComplete = true
    }

    @MainActor
    func completeOnboardingAndSaveProfile() async {
        profile.onboardingComplete = true
        await saveProfileToSupabase()
    }

    func saveListingRequirement(_ requirement: ListingRequirement, flow: AppFlow) {
        listingRequirement = requirement
        userRequirement = nil
    }

    func saveUserRequirement(_ requirement: UserRequirement, flow: AppFlow) {
        userRequirement = requirement
        listingRequirement = nil
    }

    @MainActor
    func loadListingFromSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        userRequirement = nil
        listingRequirement = nil
        do {
            if let record = try await SupabaseAuthService.shared.fetchUserListing(userID: userID) {
                if record.flow == "flatmates" {
                    listingRequirement = ListingRequirement(
                        property: record.title,
                        state: record.state,
                        city: record.city,
                        budget: record.budget,
                        area: record.adressLine.isEmpty ? record.landmark : record.adressLine,
                        moveIn: record.moveInDate
                    )
                } else {
                    userRequirement = UserRequirement(
                        state: record.state,
                        city: record.city,
                        budget: record.budget,
                        flatName: record.title,
                        flatType: record.propertyType,
                        furnishing: record.furnishing,
                        description: record.description,
                        addressLine: record.adressLine,
                        landmark: "",
                        postalCode: record.postalCode,
                        imageDataList: []
                    )
                }
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    @MainActor
    func saveListingToSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        let record: SupabaseListing?
        if let requirement = listingRequirement {
            record = SupabaseListing(
                id: UUID(),
                userID: userID,
                flow: "flatmates",
                title: requirement.property,
                description: "",
                state: requirement.state,
                city: requirement.city,
                adressLine: requirement.area,
                landmark: "",
                postalCode: "",
                budget: requirement.budget,
                propertyType: requirement.property,
                roomType: "",
                furnishing: "",
                moveInDate: requirement.moveIn,
                imageURLs: []
            )
        } else if let requirement = userRequirement {
            record = SupabaseListing(
                id: UUID(),
                userID: userID,
                flow: "listings",
                title: requirement.flatName,
                description: requirement.description,
                state: requirement.state,
                city: requirement.city,
                adressLine: requirement.addressLine,
                landmark: [requirement.addressLine, requirement.landmark].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: ", "),
                postalCode: requirement.postalCode,
                budget: requirement.budget,
                propertyType: requirement.flatType,
                roomType: "",
                furnishing: requirement.furnishing,
                moveInDate: "",
                imageURLs: []
            )
        } else {
            record = nil
        }
        guard let record else { return }
        do {
            try await SupabaseAuthService.shared.upsertUserListing(record)
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    @MainActor
    func loadSavedItemsFromSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        listings = listings.map { listing in
            var copy = listing
            copy.isSaved = false
            return copy
        }
        flatmates = flatmates.map { flatmate in
            var copy = flatmate
            copy.isSaved = false
            return copy
        }
        do {
            let items = try await SupabaseAuthService.shared.fetchSavedItems(userID: userID)
            for item in items {
                if item.itemType == "flatmate" {
                    if let index = flatmates.firstIndex(where: { stableTargetID(for: $0.name) == item.targetID }) {
                        flatmates[index].isSaved = true
                    }
                } else if item.itemType == "listing" {
                    if let index = listings.firstIndex(where: { stableTargetID(for: $0.title) == item.targetID }) {
                        listings[index].isSaved = true
                    }
                }
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    @MainActor
    func loadChatRequestsFromSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        chats = []
        outgoingChatRequests = []
        incomingChatRequests = []
        do {
            let requests = try await SupabaseAuthService.shared.fetchChatRequests(userID: userID)
            var seenNames = Set<String>()
            for request in requests {
                let chatRequest = ChatRequest(
                    name: displayName(for: request),
                    kind: kind(for: request)
                )
                guard seenNames.insert(chatRequest.name).inserted else { continue }
                switch request.status.lowercased() {
                case "accepted":
                    unlockedChatNames.insert(chatRequest.name)
                    if !chats.contains(where: { $0.name == chatRequest.name }) {
                        chats.insert(
                            ChatPreview(
                                name: chatRequest.name,
                                lastMessage: "Messaging unlocked",
                                hasUnread: true,
                                avatarSystemImage: "person.fill",
                                avatarColor: .accentColor
                            ),
                            at: 0
                        )
                    }
                case "rejected":
                    continue
                default:
                    outgoingChatRequests.append(chatRequest)
                    if !chats.contains(where: { $0.name == chatRequest.name }) {
                        chats.insert(
                            ChatPreview(
                                name: chatRequest.name,
                                lastMessage: "Request sent +",
                                hasUnread: true,
                                avatarSystemImage: "person.fill",
                                avatarColor: .accentColor
                            ),
                            at: 0
                        )
                    }
                }
            }
            if incomingChatRequests.isEmpty {
                let demoRequest = ChatRequest(name: "Aman", kind: .flatmate)
                incomingChatRequests = [demoRequest]
                if !chats.contains(where: { $0.name == demoRequest.name }) {
                    chats.insert(
                        ChatPreview(
                            name: demoRequest.name,
                            lastMessage: "Request received",
                            hasUnread: true,
                            avatarSystemImage: "person.fill",
                            avatarColor: .accentColor
                        ),
                        at: 0
                    )
                }
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    @MainActor
    func loadChatRatingsFromSupabase() async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        chatRatings = []
        do {
            chatRatings = try await SupabaseAuthService.shared.fetchChatRatings(userID: userID).map {
                ChatRating(
                    id: $0.id,
                    peerName: $0.peerName,
                    rating: $0.rating,
                    review: $0.review,
                    createdAt: $0.createdAt
                )
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    func profileForFlatmate(named name: String) -> Profile {
        return Profile(name: name, gender: "Male", flatType: "2 BHK", lookingFor: "Any", rent: "₹10,000/month", age: "23")
    }

    func compatibility(for percent: Int) -> SuitabilityData {
        if percent < 45 {
            return SuitabilityData(
                percent: percent,
                matches: ["Budget", "Move-in timeline"],
                mismatches: ["Night routine", "Cleaning habits", "Guests", "Late calls", "Household responsibilities"]
            )
        } else if percent < 70 {
            return SuitabilityData(
                percent: percent,
                matches: ["Budget", "Guests", "Move-in timeline"],
                mismatches: ["Cleaning habits", "Night routine", "Communication"]
            )
        } else {
            return SuitabilityData(
                percent: percent,
                matches: ["Budget", "Cleaning habits", "Night routine", "Guests", "Communication"],
                mismatches: ["Pets", "Cooking schedule"]
            )
        }
    }

    func compatibilityForFlatmate(named name: String) -> SuitabilityData {
        compatibility(for: flatmate(named: name)?.match ?? 50)
    }

    func compatibilityForListing(named title: String) -> SuitabilityData {
        compatibility(for: listing(named: title)?.match ?? 60)
    }

    func addChatIfNeeded(name: String) {
        if !chats.contains(where: { $0.name == name }) {
            let chat = ChatPreview(
                name: name,
                lastMessage: "Request sent +",
                hasUnread: true,
                avatarSystemImage: "person.fill",
                avatarColor: .accentColor
            )
            chats.insert(chat, at: 0)
        }
    }

    func upsertPendingChatPreview(for name: String) {
        guard !blockedChatNames.contains(name) else { return }
        if let index = chats.firstIndex(where: { $0.name == name }) {
            chats[index].lastMessage = "Request sent +"
            chats[index].hasUnread = true
        } else {
            let chat = ChatPreview(
                name: name,
                lastMessage: "Request sent +",
                hasUnread: true,
                avatarSystemImage: "person.fill",
                avatarColor: .accentColor
            )
            chats.insert(chat, at: 0)
        }
    }

    func rebuildChatsFromOutgoingRequests() {
        chats = []
        let visibleNames = Array(Set(outgoingChatRequests.map(\.name)))
        for name in visibleNames.reversed() {
            let chat = ChatPreview(
                name: name,
                lastMessage: "Request sent +",
                hasUnread: true,
                avatarSystemImage: "person.fill",
                avatarColor: .accentColor
            )
            chats.insert(chat, at: 0)
        }
    }

    func canSendChatRequest(to name: String) -> Bool {
        !blockedChatNames.contains(name)
        && !outgoingChatRequests.contains(where: { $0.name == name })
        && !unlockedChatNames.contains(name)
    }

    func sendChatRequest(to name: String, kind: ChatRequestKind) {
        guard canSendChatRequest(to: name) else { return }
        outgoingChatRequests.removeAll(where: { $0.name == name })
        outgoingChatRequests.insert(ChatRequest(name: name, kind: kind), at: 0)
        rebuildChatsFromOutgoingRequests()
        Task {
            await persistChatRequest(name: name, kind: kind, status: "pending")
        }
    }

    func acceptIncomingRequest(_ request: ChatRequest) {
        incomingChatRequests.removeAll(where: { $0.id == request.id })
        unlockedChatNames.insert(request.name)
        if !chats.contains(where: { $0.name == request.name }) {
            let chat = ChatPreview(
                name: request.name,
                lastMessage: "Messaging unlocked",
                hasUnread: true,
                avatarSystemImage: "person.fill",
                avatarColor: .accentColor
            )
            chats.insert(chat, at: 0)
        } else if let index = chats.firstIndex(where: { $0.name == request.name }) {
            chats[index].lastMessage = "Messaging unlocked"
            chats[index].hasUnread = true
        }
    }

    func declineIncomingRequest(_ request: ChatRequest) {
        incomingChatRequests.removeAll(where: { $0.id == request.id })
    }

    func revokeOutgoingRequest(_ request: ChatRequest) {
        outgoingChatRequests.removeAll(where: { $0.id == request.id })
        if let index = chats.firstIndex(where: { $0.name == request.name }) {
            if !unlockedChatNames.contains(request.name) {
                chats.remove(at: index)
            }
        }
        if let listingIndex = listings.firstIndex(where: { $0.title == request.name || $0.name == request.name }) {
            listings[listingIndex].requestSent = false
        }
        if let flatmateIndex = flatmates.firstIndex(where: { $0.name == request.name }) {
            flatmates[flatmateIndex].requestSent = false
        }
    }

    func deleteChat(named name: String) {
        chats.removeAll(where: { $0.name == name })
        unlockedChatNames.remove(name)
    }

    func blockChat(named name: String) {
        blockedChatNames.insert(name)
        chats.removeAll(where: { $0.name == name })
        outgoingChatRequests.removeAll(where: { $0.name == name })
        incomingChatRequests.removeAll(where: { $0.name == name })
        unlockedChatNames.remove(name)
    }

    func isMessagingUnlocked(with name: String) -> Bool {
        unlockedChatNames.contains(name) && !blockedChatNames.contains(name)
    }

    func saveQuizAnswer(question: QuizQuestion, answer: String) {
        Task { [weak self] in
            await self?.persistQuizAnswerToSupabase(questionKey: question.key, answer: answer)
        }
    }

    @MainActor
    func persistQuizAnswerToSupabase(questionKey: String, answer: String) async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        var updatedProfile = profile
        updatedProfile.quizAnswers[questionKey] = answer
        let record = SupabaseUserProfile(from: updatedProfile, id: userID)
        do {
            try await SupabaseAuthService.shared.upsertUserProfile(record)
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    @MainActor
    func loadSeedCatalogFromSupabase() async {
#if canImport(Supabase)
        do {
            let finalListings = try await SupabaseAuthService.shared.fetchSeedListings()
            let finalFlatmates = try await SupabaseAuthService.shared.fetchSeedFlatmates()
            let finalQuestions = try await SupabaseAuthService.shared.fetchSeedQuizQuestions()

            if !finalListings.isEmpty {
                listings = finalListings.map {
                    ListingItem(
                        name: $0.name,
                        title: $0.title,
                        location: $0.location,
                        price: $0.price,
                        time: $0.time,
                        match: $0.match,
                        imageNames: $0.imageNames
                    )
                }
            }

            if !finalFlatmates.isEmpty {
                flatmates = finalFlatmates.map {
                    Flatmate(
                        name: $0.name,
                        subtitle: $0.subtitle,
                        match: $0.match,
                        location: $0.location,
                        price: $0.price,
                        isSaved: false,
                        requestSent: false
                    )
                }
            }

            if !finalQuestions.isEmpty {
                quizQuestions = finalQuestions.map {
                    QuizQuestion(
                        question: $0.question,
                        options: $0.options,
                        key: $0.key
                    )
                }
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    func sendMessage(_ message: ChatMessage) {
        messages.append(message)
    }

    func rating(for peerName: String) -> ChatRating? {
        chatRatings.first(where: { $0.peerName == peerName })
    }

    func canRateChat(with name: String) -> Bool {
        isMessagingUnlocked(with: name) && !blockedChatNames.contains(name)
    }

    @MainActor
    func saveChatRating(peerName: String, itemType: String, rating: Int, review: String) async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        let trimmedReview = review.trimmingCharacters(in: .whitespacesAndNewlines)
        let record = SupabaseChatRating(
            id: UUID(),
            userID: userID,
            peerName: peerName,
            itemType: itemType,
            rating: rating,
            review: trimmedReview,
            createdAt: Date(),
            updatedAt: Date()
        )
        do {
            try await SupabaseAuthService.shared.upsertChatRating(record)
            chatRatings.removeAll(where: { $0.peerName == peerName })
            chatRatings.insert(
                ChatRating(id: record.id, peerName: peerName, rating: rating, review: trimmedReview, createdAt: record.createdAt),
                at: 0
            )
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    func persistSavedItem(type: String, targetID: UUID, isSaved: Bool) async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        do {
            if isSaved {
                try await SupabaseAuthService.shared.upsertSavedItem(
                    SupabaseSavedItem(
                        id: UUID(),
                        userID: userID,
                        itemType: type,
                        targetID: targetID,
                        createdAt: Date(),
                        updatedAt: Date()
                    )
                )
            } else {
                try await SupabaseAuthService.shared.deleteSavedItem(userID: userID, itemType: type, targetID: targetID)
            }
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    func persistChatRequest(name: String, kind: ChatRequestKind, status: String) async {
#if canImport(Supabase)
        guard let userID = await SupabaseAuthService.shared.currentUserID() else { return }
        do {
            try await SupabaseAuthService.shared.upsertChatRequest(
                SupabaseChatRequest(
                    id: UUID(),
                    senderID: userID,
                    recieverID: stableTargetID(for: name),
                    itemType: kind == .flatmate ? "flatmate" : "listing",
                    targetID: stableTargetID(for: name),
                    status: status,
                    createdAt: Date(),
                    updatedAt: Date()
                )
            )
        } catch {
            authErrorMessage = error.localizedDescription
        }
#endif
    }

    func stableTargetID(for text: String) -> UUID {
        let normalized = normalizedSearchText(text)
        let hash = hashValue(normalized)
        var bytes = [UInt8](repeating: 0, count: 16)
        withUnsafeBytes(of: hash.bigEndian) { source in
            for (index, byte) in source.enumerated() {
                bytes[index] = byte
                bytes[index + 8] = byte ^ 0xA5
            }
        }
        bytes[6] = (bytes[6] & 0x0F) | 0x30
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    func kind(for request: SupabaseChatRequest) -> ChatRequestKind {
        request.itemType.lowercased() == "flatmate" ? .flatmate : .listing
    }

    func displayName(for request: SupabaseChatRequest) -> String {
        if request.itemType.lowercased() == "flatmate" {
            return flatmate(matching: request.targetID)?.name ?? request.targetID.uuidString
        }
        return listing(matching: request.targetID)?.title ?? request.targetID.uuidString
    }

    func normalizedSearchText(_ text: String) -> String {
        text
            .lowercased()
            .replacingOccurrences(of: "gurugram", with: "gurgaon")
            .replacingOccurrences(of: "noida extension", with: "greater noida")
            .replacingOccurrences(of: "knowledge park", with: "greater noida")
            .replacingOccurrences(of: "r k puram", with: "rk puram")
            .replacingOccurrences(of: "south delhi", with: "delhi")
            .replacingOccurrences(of: "new delhi", with: "delhi")
    }

    func hashValue(_ text: String) -> UInt64 {
        var hash: UInt64 = 5381
        for byte in text.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        }
        return hash
    }

    func flatmate(named name: String) -> Flatmate? {
        flatmates.first(where: { $0.name == name })
    }

    func listing(named title: String) -> ListingItem? {
        listings.first(where: { $0.title == title || $0.name == title })
    }

    func flatmate(matching targetID: UUID) -> Flatmate? {
        flatmates.first(where: { stableTargetID(for: $0.name) == targetID })
    }

    func listing(matching targetID: UUID) -> ListingItem? {
        listings.first(where: { stableTargetID(for: $0.title) == targetID || stableTargetID(for: $0.name) == targetID })
    }

    func resetProfile() {
        profile = UserProfile()
        hasLoadedProfile = false
        userRequirement = nil
        listingRequirement = nil
        resetAccountScopedState()
    }

    func resetAccountScopedState() {
        resetTransientAccountData()
    }

    func resetTransientAccountData() {
        listings = listings.map { listing in
            var copy = listing
            copy.isSaved = false
            copy.requestSent = false
            return copy
        }
        flatmates = flatmates.map { flatmate in
            var copy = flatmate
            copy.isSaved = false
            copy.requestSent = false
            return copy
        }
        savedItemKeys.removeAll()
        chats = []
        outgoingChatRequests = []
        incomingChatRequests = []
        messages = []
    }

    func toggleSaveListing(_ listing: ListingItem) {
        if let index = listings.firstIndex(where: { $0.id == listing.id }) {
            listings[index].isSaved.toggle()
            let targetID = stableTargetID(for: listing.title)
            Task {
                await persistSavedItem(type: "listing", targetID: targetID, isSaved: listings[index].isSaved)
            }
        }
    }

    func toggleSave(_ flatmate: Flatmate) {
        if let index = flatmates.firstIndex(where: { $0.id == flatmate.id }) {
            flatmates[index].isSaved.toggle()
            let targetID = stableTargetID(for: flatmate.name)
            Task {
                await persistSavedItem(type: "flatmate", targetID: targetID, isSaved: flatmates[index].isSaved)
            }
        }
    }

    func toggleRequestSent(for listing: ListingItem) {
        if let index = listings.firstIndex(where: { $0.id == listing.id }) {
            listings[index].requestSent = true
        }
    }

    func markRequestSent(for flatmate: Flatmate) {
        if let index = flatmates.firstIndex(where: { $0.id == flatmate.id }) {
            flatmates[index].requestSent = true
        }
    }

    func recommendedListings(limit: Int = 6) -> [ListingItem] {
        let cityFiltered = cityMatchedListings(listings)
        let ranked = cityFiltered.map { item in
            (item: item, score: recommendationScore(for: item))
        }
        .sorted { lhs, rhs in
            if lhs.score == rhs.score {
                return tieBreakByStableHash(lhs.item, rhs.item)
            }
            return lhs.score > rhs.score
        }
        .map(\.item)

        return Array(ranked.prefix(limit))
    }

    func recommendedFlatmates(limit: Int = 6) -> [Flatmate] {
        let cityFiltered = cityMatchedFlatmates(flatmates)
        let ranked = cityFiltered.map { item in
            (item: item, score: recommendationScore(for: item))
        }
        .sorted { lhs, rhs in
            if lhs.score == rhs.score {
                return tieBreakByStableHash(lhs.item, rhs.item)
            }
            return lhs.score > rhs.score
        }
        .map(\.item)

        return Array(ranked.prefix(limit))
    }

    private func cityMatchedListings(_ source: [ListingItem]) -> [ListingItem] {
        let city = normalizedRequirementCity()
        guard !city.isEmpty else { return source }
        return source.filter { normalizedSearchText("\($0.location) \($0.title) \($0.name)").contains(city) }
    }

    private func cityMatchedFlatmates(_ source: [Flatmate]) -> [Flatmate] {
        let city = normalizedRequirementCity()
        guard !city.isEmpty else { return source }
        return source.filter { normalizedSearchText("\($0.location) \($0.subtitle) \($0.name)").contains(city) }
    }

    private func recommendationScore(for item: ListingItem) -> Int {
        let normalizedSeed = rankingSeed()
        var score = item.match
        score += shuffleOffset(for: item, seed: normalizedSeed)

        let requirementCity = activeRequirementCity().lowercased()
        let requirementBudget = activeRequirementBudget()
        let searchable = "\(item.title) \(item.location) \(item.name)".lowercased()

        if !requirementCity.isEmpty {
            if searchable.contains(requirementCity) {
                score += 30
            } else if item.location.lowercased().contains(requirementCity.components(separatedBy: " ").first ?? "") {
                score += 12
            }
        }

        if let budget = requirementBudget {
            let itemBudget = listingMonthlyBudget(item)
            if itemBudget <= budget {
                let difference = budget - itemBudget
                score += 40
                score += max(0, 18 - (difference / 500))
            } else {
                let difference = itemBudget - budget
                score -= min(45, max(8, difference / 250))
            }
        }

        if profile.preferredFlow == "listings" {
            score += 6
        }

        let quizText = profile.quizAnswers.values.joined(separator: " ").lowercased()
        if quizText.contains("quiet") || quizText.contains("silent") {
            if searchable.contains("quiet") || searchable.contains("silent") || searchable.contains("private") {
                score += 8
            }
        }
        if quizText.contains("clean") {
            if searchable.contains("clean") || searchable.contains("furnished") || searchable.contains("premium") {
                score += 6
            }
        }
        if quizText.contains("night owl") || quizText.contains("late") {
            if searchable.contains("studio") || searchable.contains("shared") {
                score += 4
            }
        }

        return score
    }

    private func recommendationScore(for item: Flatmate) -> Int {
        let normalizedSeed = rankingSeed()
        var score = item.match
        score += shuffleOffset(for: item.name, title: item.subtitle, location: item.location, seed: normalizedSeed)

        let requirementCity = activeRequirementCity().lowercased()
        let searchable = "\(item.name) \(item.subtitle) \(item.location)".lowercased()

        if !requirementCity.isEmpty {
            if searchable.contains(requirementCity) {
                score += 28
            } else if item.location.lowercased().contains(requirementCity.components(separatedBy: " ").first ?? "") {
                score += 12
            }
        }

        if let budget = activeRequirementBudget() {
            let itemBudget = flatmateMonthlyBudget(item)
            if itemBudget <= budget {
                let difference = budget - itemBudget
                score += 32
                score += max(0, 14 - (difference / 500))
            } else {
                let difference = itemBudget - budget
                score -= min(40, max(8, difference / 250))
            }
        }

        if profile.preferredFlow == "flatmates" {
            score += 8
        }

        let quizText = profile.quizAnswers.values.joined(separator: " ").lowercased()
        if quizText.contains("quiet") || quizText.contains("silent") {
            if searchable.contains("quiet") || searchable.contains("silent") || searchable.contains("private") {
                score += 8
            }
        }
        if quizText.contains("clean") {
            if searchable.contains("clean") || searchable.contains("organized") || searchable.contains("tidy") {
                score += 6
            }
        }
        if quizText.contains("guest") || quizText.contains("social") {
            if searchable.contains("friendly") || searchable.contains("social") || searchable.contains("outgoing") {
                score += 6
            }
        }

        return score
    }

    private func normalizedRequirementCity() -> String {
        normalizedSearchText(activeRequirementCity())
    }

    private func activeRequirementCity() -> String {
        userRequirement?.city ?? listingRequirement?.city ?? profile.city
    }

    private func activeRequirementBudget() -> Int? {
        parseCurrency(activeRequirementBudgetText())
    }

    private func activeRequirementBudgetText() -> String {
        userRequirement?.budget ?? listingRequirement?.budget ?? ""
    }

    private func parseCurrency(_ text: String) -> Int? {
        let digits = text.filter(\.isNumber)
        return Int(digits)
    }

    private func listingMonthlyBudget(_ item: ListingItem) -> Int {
        parseCurrency(item.price) ?? 0
    }

    private func flatmateMonthlyBudget(_ item: Flatmate) -> Int {
        parseCurrency(item.price) ?? 0
    }

    private func shuffleOffset(for item: ListingItem, seed: String) -> Int {
        stableHashValue("\(item.id.uuidString)|\(seed)") % 9
    }

    private func shuffleOffset(for name: String, title: String, location: String, seed: String) -> Int {
        stableHashValue("\(name)|\(title)|\(location)|\(seed)") % 9
    }

    private func tieBreakByStableHash(_ lhs: ListingItem, _ rhs: ListingItem) -> Bool {
        stableHashValue(lhs.title) < stableHashValue(rhs.title)
    }

    private func tieBreakByStableHash(_ lhs: Flatmate, _ rhs: Flatmate) -> Bool {
        stableHashValue(lhs.name) < stableHashValue(rhs.name)
    }

    private func stableHashValue(_ text: String) -> Int {
        abs(text.unicodeScalars.reduce(5381) { ($0 << 5) &+ $0 &+ Int($1.value) })
    }

    func rankingSeed() -> String {
        let quizBits = profile.quizAnswers
            .sorted(by: { $0.key < $1.key })
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "|")
        return [
            profile.id.uuidString,
            profile.fullName,
            profile.email,
            profile.city,
            profile.preferredFlow,
            userRequirement?.city ?? listingRequirement?.city ?? "",
            userRequirement?.budget ?? listingRequirement?.budget ?? "",
            quizBits
        ]
        .joined(separator: "||")
    }
}
