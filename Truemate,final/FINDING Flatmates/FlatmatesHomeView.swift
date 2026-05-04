import SwiftUI
import UIKit

struct FlatmatesHomeView: View {

    @Environment(AppDataStore.self) private var store
    @State private var searchText = ""
    @State private var showGuestAlert = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Matches")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 2)

                if let data = store.userRequirement {
                    VStack(alignment: .leading, spacing: 12) {
                        ZStack(alignment: .topTrailing) {
                            if !data.imageDataList.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(data.imageDataList.indices, id: \.self) { index in
                                            if let uiImage = UIImage(data: data.imageDataList[index]) {
                                                Image(uiImage: uiImage)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 240, height: 160)
                                                    .clipped()
                                                    .cornerRadius(18)
                                            }
                                        }
                                    }
                                }
                            } else {
                                RoundedRectangle(cornerRadius: 18)
                                    .fill(Color(.systemGray5))
                                    .frame(height: 160)
                            }

                            Group {
                                if store.isGuestUser {
                                    Button {
                                        showGuestAlert = true
                                    } label: {
                                        Image(systemName: "pencil")
                                            .foregroundColor(.black)
                                            .padding(8)
                                            .background(Color.white.opacity(0.9))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    NavigationLink(destination: CreatePostView2(userData: userRequirementBinding)) {
                                        Image(systemName: "pencil")
                                            .foregroundColor(.black)
                                            .padding(8)
                                            .background(Color.white.opacity(0.9))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(6)
                        }

                        Text(data.flatName)
                            .font(.system(size: 18, weight: .semibold))

                        Text("\(data.flatType) • \(data.furnishing)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)

                        if !data.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(data.description)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            if !data.addressLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(data.addressLine)
                                    .foregroundColor(.secondary)
                            }
                            Text("\(data.city), \(data.state) \(data.postalCode)")
                                .foregroundColor(.secondary)
                            if !data.landmark.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("Landmark: \(data.landmark)")
                                    .foregroundColor(.secondary)
                            }
                            Text("Rent: \(data.budget)")
                                .fontWeight(.medium)
                        }

                        if store.isGuestUser {
                            guestHint("Sign in and complete the quiz to unlock suitability score.")
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20)
                    .padding(.horizontal)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Got a co-living space or room? Post it and find a flatmate")
                            .font(.system(size: 18, weight: .bold))

                        Text("Tell us about your space, rent and images. Sit back and explore profiles that match your score")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)

                        if store.isGuestUser {
                            Button {
                                showGuestAlert = true
                            } label: {
                                Text("Create post")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.accentColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        } else {
                            NavigationLink(destination: CreatePostView2(userData: userRequirementBinding)) {
                                Text("Create post")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.accentColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20)
                    .padding(.horizontal)
                }

                Text("Flatmates based on your preferences")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                VStack(spacing: 0) {
                    NavigationLink(destination: AllFlatmatesView()) {
                        HStack {
                            Text("All Flatmates")
                                .foregroundColor(.accentColor)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.accentColor)
                        }
                        .padding()
                    }
                    .buttonStyle(.plain)

                    ForEach(Array(recommendedFlatmates.prefix(3)).indices, id: \.self) { index in
                        let flatmate = Array(recommendedFlatmates.prefix(3))[index]
                        NavigationLink(destination: ProfileDetailView2(name: flatmate.name)) {
                            FlatmateCard(
                                flatmate: flatmate,
                                onHeartTap: {
                                    store.toggleSave(flatmate)
                                }
                            )
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                        }
                        .buttonStyle(.plain)

                        if index != min(2, filteredFlatmates.count - 1) {
                            Divider()
                                .padding(.leading, 24)
                        }
                    }

                }
                .background(Color.white)
                .cornerRadius(20)
                .padding(.horizontal)

                Spacer(minLength: 100)
            }
        }
        .background(Color(.systemGray6))
        .alert("Sign in required", isPresented: $showGuestAlert) {
            Button("OK") {
                store.shouldShowSignIn = true
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Create post is available after you sign in and create an account.")
        }
    }

    var filteredFlatmates: [Flatmate] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return store.recommendedFlatmates(limit: 20)
        }

        return store.recommendedFlatmates(limit: 20).filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
            || $0.location.localizedCaseInsensitiveContains(searchText)
            || $0.subtitle.localizedCaseInsensitiveContains(searchText)
        }
    }

    var recommendedFlatmates: [Flatmate] {
        Array(filteredFlatmates.prefix(6))
    }

    var userRequirementBinding: Binding<UserRequirement?> {
        Binding(
            get: { store.userRequirement },
            set: { store.userRequirement = $0 }
        )
    }

    func guestHint(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemGray6))
            .cornerRadius(12)
    }
}

#Preview {
    NavigationStack {
        FlatmatesHomeView()
            .environment(AppDataStore())
    }
}
