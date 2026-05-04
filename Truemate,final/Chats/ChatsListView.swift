import SwiftUI

struct ChatsListView: View {
    @Environment(AppDataStore.self) private var store

    @State private var showEditChats = false
    @State private var showRequestsSent = false
    @State private var showRequestsReceived = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text("Chats")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.primary)

                    Spacer()

                    Menu {
                        Button {
                            showEditChats = true
                        } label: {
                            Label("Edit chats", systemImage: "pencil")
                        }
                        Button {
                            showRequestsSent = true
                        } label: {
                            Label("Requests sent", systemImage: "paperplane")
                        }
                        Button {
                            showRequestsReceived = true
                        } label: {
                            Label("Requests received", systemImage: "tray")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 18)

                if visibleChats.isEmpty {
                    Text("No chats yet")
                        .font(.system(size: 18, weight: .semibold))
                        .padding(.top, 8)
                        .frame(maxWidth: .infinity)
                } else {
                    ForEach(visibleChats.indices, id: \.self) { index in
                        let chat = visibleChats[index]
                        NavigationLink(destination: SendMessageRequestView(contactName: chat.name)) {
                            chatRow(chat)
                        }
                        .buttonStyle(.plain)

                        if index != visibleChats.count - 1 {
                            Divider()
                                .padding(.leading, 28)
                        }
                    }
                }
            }
        }
        .background(Color(.systemBackground))
        .navigationDestination(isPresented: $showEditChats) {
            EditChatsView()
                .environment(store)
        }
        .navigationDestination(isPresented: $showRequestsSent) {
            RequestsSentView()
                .environment(store)
        }
        .navigationDestination(isPresented: $showRequestsReceived) {
            RequestsReceivedView()
                .environment(store)
        }
    }

    private var visibleChats: [ChatPreview] {
        var seen = Set<String>()
        return store.chats.filter { !store.blockedChatNames.contains($0.name) && seen.insert($0.name).inserted }
    }

    private func chatRow(_ chat: ChatPreview) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 8, height: 8)

            Circle()
                .fill(chat.avatarColor.opacity(0.25))
                .frame(width: 48, height: 48)
                .overlay(
                    Image(systemName: chat.avatarSystemImage)
                        .foregroundColor(chat.avatarColor)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(chat.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.primary)

                Text(chat.lastMessage)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(Color(.systemGray3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

private struct RequestsSentView: View {
    @Environment(AppDataStore.self) private var store

    var body: some View {
        List {
            if store.outgoingChatRequests.isEmpty {
                Text("No requests sent yet")
                    .foregroundColor(.secondary)
            } else {
                ForEach(store.outgoingChatRequests) { request in
                    NavigationLink(destination: requestDestination(for: request)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(request.name)
                                .font(.system(size: 16, weight: .medium))
                            Text("Request sent +")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.revokeOutgoingRequest(request)
                        } label: {
                            Label("Revoke", systemImage: "xmark.circle.fill")
                        }
                    }
                }
            }
        }
        .navigationTitle("Requests sent")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func requestDestination(for request: ChatRequest) -> some View {
        destinationView(for: request)
    }

    @ViewBuilder
    private func destinationView(for request: ChatRequest) -> some View {
        if store.flatmate(named: request.name) != nil || request.kind == .flatmate {
            ProfileDetailView2(name: request.name).environment(store)
        } else {
            ProfileDetailView(name: request.name).environment(store)
        }
    }
}

private struct RequestsReceivedView: View {
    @Environment(AppDataStore.self) private var store

    var body: some View {
        List {
            if store.incomingChatRequests.isEmpty {
                Text("No requests received")
                    .foregroundColor(.secondary)
            } else {
                ForEach(store.incomingChatRequests) { request in
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(request.name)
                                .font(.system(size: 16, weight: .medium))
                            Text("Wants to message you")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }

                        NavigationLink(destination: requestDestination(for: request)) {
                            Text("View profile")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.accentColor)
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 10) {
                            Button {
                                store.declineIncomingRequest(request)
                            } label: {
                                Text("Decline")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color(.systemGray5))
                                    .foregroundColor(.primary)
                                    .cornerRadius(12)
                            }

                            Button {
                                store.acceptIncomingRequest(request)
                            } label: {
                                Text("Accept")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.accentColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .navigationTitle("Requests received")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func requestDestination(for request: ChatRequest) -> some View {
        destinationView(for: request)
    }

    @ViewBuilder
    private func destinationView(for request: ChatRequest) -> some View {
        if store.flatmate(named: request.name) != nil || request.kind == .flatmate {
            ProfileDetailView2(name: request.name).environment(store)
        } else {
            ProfileDetailView(name: request.name).environment(store)
        }
    }
}

private struct EditChatsView: View {
    @Environment(AppDataStore.self) private var store

    var body: some View {
        List {
            if store.chats.isEmpty {
                Text("No chats to edit")
                    .foregroundColor(.secondary)
            } else {
                ForEach(store.chats) { chat in
                    Text(chat.name)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                store.deleteChat(named: chat.name)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button(role: .destructive) {
                                store.blockChat(named: chat.name)
                            } label: {
                                Label("Block", systemImage: "hand.raised.fill")
                            }
                        }
                }
            }
        }
        .navigationTitle("Edit chats")
        .navigationBarTitleDisplayMode(.inline)
    }
}
