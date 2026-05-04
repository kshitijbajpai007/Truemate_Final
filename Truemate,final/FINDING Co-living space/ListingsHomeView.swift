import SwiftUI

struct ListingsHomeView: View {

    @Environment(AppDataStore.self) private var store
    @State private var searchText = ""
    @State private var showGuestAlert = false

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                Text("Matches")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 2)

                if let data = store.listingRequirement {
                    VStack(spacing: 0) {
                        HStack {
                            Spacer()

                            if store.isGuestUser {
                                Button {
                                    showGuestAlert = true
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(.primary)
                                        .padding(8)
                                        .background(Color(.systemGray5))
                                        .clipShape(Circle())
                                }
                            } else {
                                NavigationLink(destination: CreatePostScreen(userData: listingRequirementBinding)) {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(.primary)
                                        .padding(8)
                                        .background(Color(.systemGray5))
                                        .clipShape(Circle())
                                }
                            }
                        }
                        .padding()

                        Divider()

                        RequirementRow(icon: "location.fill", title: "Location", value: "\(data.area), \(data.city)")
                        Divider()
                        RequirementRow(icon: "indianrupeesign.circle.fill", title: "Budget", value: "₹\(data.budget)/Month")
                        Divider()
                        RequirementRow(icon: "calendar", title: "Move-in", value: data.moveIn)
                    }
                    .background(Color.white)
                    .cornerRadius(20)
                    .padding(.horizontal)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("You haven’t added your flat requirement yet")
                            .font(.system(size: 18, weight: .bold))

                        Text("Tell us your budget, location and preferences so we can show matching co-living spaces.")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)

                        if store.isGuestUser {
                            Button {
                                showGuestAlert = true
                            } label: {
                                HStack {
                                    Image(systemName: "plus")
                                    Text("Add requirements")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor)
                                .foregroundStyle(.white)
                                .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        } else {
                            NavigationLink(destination: CreatePostScreen(userData: listingRequirementBinding)) {
                                HStack {
                                    Image(systemName: "plus")
                                    Text("Add requirements")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor)
                                .foregroundStyle(.white)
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

                Text("Listings based on your preferences")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                VStack(spacing: 0) {
                    NavigationLink(destination: AllListingsView()) {
                        HStack {
                            Text("All Listings")
                                .foregroundColor(.accentColor)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.accentColor)
                        }
                        .padding()
                    }
                    .buttonStyle(.plain)

                    VStack(spacing: 12) {
                        ForEach(recommendedListings.prefix(3)) { item in
                            NavigationLink(destination: ProfileDetailView(name: item.title)) {
                                ListingCard(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
                .background(Color.white)
                .cornerRadius(20)
                .padding(.horizontal)

                Text("Post your requirements to get better matches and a genuine suitability score.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
        }
        .alert("Sign in required", isPresented: $showGuestAlert) {
            Button("OK") {
                store.shouldShowSignIn = true
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("You need to sign in or create an account to add a listing request.")
        }
    }

    var filteredListings: [ListingItem] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return store.recommendedListings(limit: 20)
        }

        return store.recommendedListings(limit: 20).filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
            || $0.location.localizedCaseInsensitiveContains(searchText)
            || $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var recommendedListings: [ListingItem] {
        Array(filteredListings.prefix(6))
    }

    var bestListingMatch: Int {
        filteredListings.first?.match ?? 0
    }

    var listingRequirementBinding: Binding<ListingRequirement?> {
        Binding(
            get: { store.listingRequirement },
            set: { store.listingRequirement = $0 }
        )
    }
}

struct RequirementRow: View {
    var icon: String
    var title: String
    var value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
            Text(title)
            Spacer()
            Text(value)
        }
        .foregroundStyle(.secondary)
        .padding()
    }
}

struct ListingCard: View {
    @Environment(AppDataStore.self) private var store
    var item: ListingItem

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(.quaternary)
                .frame(width: 70, height: 70)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))

                    if item.requestSent {
                        Text("Request sent +")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundColor(.accentColor)
                            .clipShape(Capsule())
                    }
                }

                Text(item.location)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)

                HStack {
                    Text(item.price)
                    Spacer()
                    Text(item.time)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                if !store.isGuestUser && store.listingRequirement != nil {
                    Text("\(item.match)% Suitability")
                        .font(.system(size: 11))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(item.match >= 70 ? Color.green.opacity(0.15) : item.match >= 45 ? Color.orange.opacity(0.15) : Color.red.opacity(0.15))
                        .foregroundColor(item.match >= 70 ? .green : item.match >= 45 ? .orange : .red)
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color.clear)
        .cornerRadius(16)
    }
}

#Preview {
    NavigationStack {
        ListingsHomeView()
            .environment(AppDataStore())
    }
}
