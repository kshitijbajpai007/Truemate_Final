import SwiftUI

struct ProfileDetailView2: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store

    var name: String
    @State private var showAlert = false
    @State private var showGuestAlert = false

    var body: some View {
        let flatmate = store.flatmate(named: name) ?? Flatmate(name: name, subtitle: "Looking for flatmate", match: 50, location: "Noida", price: "₹10,000/month", isSaved: false, requestSent: false)
        let requestSent = store.flatmate(named: name)?.requestSent ?? false
        let profile = store.profileForFlatmate(named: name)
        let details = store.compatibilityForFlatmate(named: name)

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
                        store.toggleSave(flatmate)
                    } label: {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: flatmate.isSaved ? "heart.fill" : "heart")
                                    .foregroundColor(flatmate.isSaved ? .red : .gray)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        Circle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 110, height: 110)
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                            )

                        HStack(spacing: 6) {
                            Text(name)
                                .font(.system(size: 24, weight: .semibold))

                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.accentColor)
                        }

                        Button {
                            if store.isGuestUser {
                                showGuestAlert = true
                            } else if !requestSent {
                                showAlert = true
                            }
                        } label: {
                            Text(requestSent ? "Message Request Sent" : "Send Message Request")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(requestSent ? Color.gray.opacity(0.35) : Color.accentColor)
                                .foregroundColor(.white)
                                .cornerRadius(16)
                        }
                        .disabled(requestSent)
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
                            NavigationLink(destination: SuitabilityDetailsView2(name: name, data: details)) {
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
                                infoRow("Gender", profile.gender)
                                Divider()
                                infoRow("Flat Type", profile.flatType)
                                Divider()
                                infoRow("Looking for", profile.lookingFor)
                                Divider()
                                infoRow("Flat Rent", profile.rent)
                                Divider()
                                infoRow("Age", profile.age)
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
                store.markRequestSent(for: flatmate)
                store.sendChatRequest(to: name, kind: .flatmate)
            }
        } message: {
            Text("Do you really want to send a message request to \(name)?")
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

    func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundColor(.gray)
            Spacer()
            Text(value)
        }
        .padding(.vertical, 10)
    }
}

#Preview {
    NavigationStack {
        ProfileDetailView2(name: "Pranjal Mishra")
            .environment(AppDataStore())
    }
}
