import SwiftUI

struct ProfileDetailView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store

    var name: String
    @State private var showAlert = false
    @State private var showGuestAlert = false

    var body: some View {
        let listing = store.listing(named: name) ?? ListingItem(name: "Owner", title: name, location: "Noida", price: "₹10,000/month", time: "Today", match: 60)
        let details = store.compatibilityForListing(named: listing.title)

        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 18) {
                HStack {
                    Button { dismiss() } label: {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 36, height: 36)
                            .overlay(Image(systemName: "chevron.left"))
                    }

                    Spacer()

                    Button {
                        store.toggleSaveListing(listing)
                    } label: {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: listing.isSaved ? "heart.fill" : "heart")
                                    .foregroundColor(listing.isSaved ? .red : .gray)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        photosStrip(listing: listing)

                        HStack(spacing: 6) {
                            Text(listing.title)
                                .font(.system(size: 24, weight: .semibold))
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.accentColor)
                        }
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)

                        Text("Hostedby \(listing.name)")
                            .foregroundColor(.secondary)

                        Button {
                            if store.isGuestUser {
                                showGuestAlert = true
                            } else if !listing.requestSent {
                                showAlert = true
                            }
                        } label: {
                            Text(listing.requestSent ? "Message Request Sent" : "Send Message Request")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(listing.requestSent ? Color.gray.opacity(0.35) : Color.accentColor)
                                .foregroundColor(.white)
                                .cornerRadius(16)
                        }
                        .disabled(listing.requestSent)
                        .padding(.horizontal, 20)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(details.matches, id: \.self) { item in
                                    Text(item)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.white)
                                        .cornerRadius(20)
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        if store.isGuestUser {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Suitability locked")
                                        .font(.system(size: 20, weight: .semibold))
                                    Text("Sign in and complete the quiz to see suitability score.")
                                        .font(.system(size: 13))
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(18)
                            .padding(.horizontal, 20)
                        } else {
                            NavigationLink(destination: SuitabilityDetailsView(title: listing.title, data: details)) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(details.percentage)% Suitability")
                                            .font(.system(size: 20, weight: .semibold))
                                        Text("Based on habits and preferences")
                                            .font(.system(size: 13))
                                            .foregroundColor(.gray)
                                    }

                                    Spacer()

                                    Circle()
                                        .fill(Color(.systemGray5))
                                        .frame(width: 30, height: 30)
                                        .overlay(Image(systemName: "chevron.right"))
                                }
                                .padding()
                                .background(Color.white)
                                .cornerRadius(18)
                                .padding(.horizontal, 20)
                            }
                            .buttonStyle(.plain)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Basic Info")
                                .font(.system(size: 16, weight: .semibold))

                            VStack(spacing: 0) {
                                detailRow("Location", listing.location)
                                Divider()
                                detailRow("Owner", listing.name)
                                Divider()
                                detailRow("Rent", listing.price)
                                Divider()
                                detailRow("Listed", listing.time)
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(18)
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .alert("Send Request?", isPresented: $showAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Send") {
                store.toggleRequestSent(for: listing)
                store.sendChatRequest(to: listing.title, kind: .listing)
            }
        } message: {
            Text("Do you really want to send a message request for \(listing.title)?")
        }
        .alert("Sign in required", isPresented: $showGuestAlert) {
            Button("OK") {
                store.shouldShowSignIn = true
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Guest users can only browse. Sign in to send message requests.")
        }
    }

    func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundColor(.gray)
            Spacer()
            Text(value)
        }
        .padding(.vertical, 10)
    }

    func photosStrip(listing: ListingItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Photos")
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(listing.imageNames.prefix(3)), id: \.self) { imageName in
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.gray.opacity(0.18))
                            .frame(width: 86, height: 86)
                            .overlay(
                                Image(systemName: imageName)
                                    .font(.system(size: 22))
                                    .foregroundColor(.gray)
                            )
                    }

                    NavigationLink(destination: ListingPhotosView(title: listing.title, imageNames: listing.imageNames)) {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.gray.opacity(0.12))
                            .frame(width: 86, height: 86)
                            .overlay(
                                VStack(spacing: 6) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.system(size: 18))
                                        .foregroundColor(.accentColor)
                                    Text("More\nPhotos")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.accentColor)
                                        .multilineTextAlignment(.center)
                                }
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 2)
            }
        }
    }
}

struct ListingPhotosView: View {
    @Environment(\.dismiss) private var dismiss

    var title: String
    var imageNames: [String]

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(imageNames, id: \.self) { imageName in
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.gray.opacity(0.15))
                            .frame(height: 170)
                            .overlay(
                                Image(systemName: imageName)
                                    .font(.system(size: 36))
                                    .foregroundColor(.gray)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("All Photos")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ProfileDetailView(name: "Private Room in Sector 62")
            .environment(AppDataStore())
    }
}
