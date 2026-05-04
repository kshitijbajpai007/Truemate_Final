import SwiftUI

struct SendMessageRequestView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store

    let contactName: String

    @State private var showMatchRequestBanner: Bool = true
    @State private var messageText: String = ""
    @State private var isMessagingLocked: Bool = true
    @State private var showRatingSheet: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            customNavigationBar

            ZStack {
                Color(UIColor.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        if showMatchRequestBanner {
                            MatchRequestBanner {
                                showMatchRequestBanner = false
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 16)
                        }

                        if !isMessagingLocked {
                            Button {
                                showRatingSheet = true
                            } label: {
                                HStack {
                                    Image(systemName: "star.fill")
                                        .foregroundStyle(Color.accentColor)
                                    Text(store.rating(for: contactName) == nil ? "Rate this connection" : "Update rating")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.white)
                                .cornerRadius(18)
                                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .padding(.top, showMatchRequestBanner ? 0 : 16)
                        }

                        ForEach(store.messages, id: \.id) { message in
                            HStack {
                                if message.isSent { Spacer() }
                                
                                Text(message.text)
                                    .font(.system(size: 16))
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color.white.opacity(0.55), lineWidth: 1)
                                    )
                                    .cornerRadius(20)
                                    .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
                                
                                if !message.isSent { Spacer() }
                            }
                            .padding(.horizontal, 16)
                        }

                        Spacer(minLength: 20)
                    }
                }
            }

            if isMessagingLocked {
                HStack {
                    Text("Messaging locked")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "lock.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }

            bottomInputField
        }
        .background(Color(UIColor.systemGroupedBackground))
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            isMessagingLocked = !store.isMessagingUnlocked(with: contactName)
            showMatchRequestBanner = store.outgoingChatRequests.contains(where: { $0.name == contactName }) && isMessagingLocked
        }
        .onChange(of: store.unlockedChatNames) { _, _ in
            isMessagingLocked = !store.isMessagingUnlocked(with: contactName)
        }
        .sheet(isPresented: $showRatingSheet) {
            ChatRatingSheet(
                peerName: contactName,
                itemType: "chat",
                existingRating: store.rating(for: contactName),
                onSave: { rating, review in
                    Task {
                        await store.saveChatRating(peerName: contactName, itemType: "chat", rating: rating, review: review)
                    }
                }
            )
            .presentationDetents([.medium, .large])
        }
    }

    private var customNavigationBar: some View {
        HStack(spacing: 12) {
            Button(action: { dismiss() }) {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 38, height: 38)
                        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }

            Spacer()

            Text(contactName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)

            Spacer()

            Button(action: {}) {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 38, height: 38)
                    Image(systemName: "phone.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }

            Button(action: {}) {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 38, height: 38)
                    Image(systemName: "video.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(UIColor.systemGroupedBackground))
    }

    private var bottomInputField: some View {
        HStack(spacing: 10) {
            TextField("Send a message...", text: $messageText)
                .font(.system(size: 15))
                .foregroundStyle(Color.primary)
                .disabled(isMessagingLocked)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)
                .cornerRadius(24)
                .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)

            Button(action: { sendMessage() }) {
                ZStack {
                    Circle()
                        .stroke(Color.accentColor, lineWidth: 2)
                        .frame(width: 40, height: 40)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .disabled(isMessagingLocked)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 28)
        .padding(.top, 4)
        .background(Color(UIColor.systemGroupedBackground))
    }

    private func sendMessage() {
        let trimmedText = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let messageToSend = trimmedText.isEmpty ? "Hey, I want to connect." : trimmedText
        let newMessage = ChatMessage(id: UUID(), text: messageToSend, isSent: true, time: "Now")
        store.sendMessage(newMessage)

        messageText = ""
    }
}

struct ChatRatingSheet: View {
    @Environment(\.dismiss) private var dismiss

    let peerName: String
    let itemType: String
    let existingRating: ChatRating?
    let onSave: (Int, String) -> Void

    @State private var selectedRating: Int = 5
    @State private var reviewText: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("Rate \(peerName)")
                    .font(.system(size: 24, weight: .bold))

                Text("You can rate only after the chat is unlocked.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            selectedRating = star
                        } label: {
                            Image(systemName: star <= selectedRating ? "star.fill" : "star")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(star <= selectedRating ? Color.accentColor : .secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                TextField("Write a short review", text: $reviewText, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(4, reservesSpace: true)

                Spacer()

                Button {
                    onSave(selectedRating, reviewText)
                    dismiss()
                } label: {
                    Text("Save Rating")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentColor)
                        .cornerRadius(16)
                }
            }
            .padding(20)
            .navigationTitle("Rating")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear {
                selectedRating = existingRating?.rating ?? 5
                reviewText = existingRating?.review ?? ""
            }
        }
    }
}

struct MatchRequestBanner: View {
    let onOkay: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 52, height: 52)
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }

            Text("Match Request Sent")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.primary)

            VStack(spacing: 10) {
                Text("We've let them know that you're interested. To keep conversations meaningful and safe, messaging will unlock once they accept your request.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)

                Text("You'll receive a notification when they respond.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            Button(action: onOkay) {
                Text("Okay")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.accentColor)
                    .cornerRadius(30)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}
