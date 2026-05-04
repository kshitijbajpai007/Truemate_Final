import SwiftUI
import UIKit
import PhotosUI

struct ProfileView2: View {

    @Environment(AppDataStore.self) private var store

    @State private var showSecuritySheet = false
    @State private var showPreferencesSheet = false
    @State private var selectedPhoto: PhotosPickerItem? = nil

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Text("Profile")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    VStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            Circle()
                                .fill(Color.gray.opacity(0.15))
                                .frame(width: 110, height: 110)
                                .overlay(
                                    Group {
                                        if !store.isGuestUser,
                                           let data = store.profile.avatarImageData,
                                           let uiImage = UIImage(data: data) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFill()
                                        } else {
                                            Image(systemName: store.isGuestUser ? "person.crop.circle.badge.questionmark" : store.profile.avatarSystemImage)
                                                .font(.system(size: 42))
                                                .foregroundColor(.gray)
                                        }
                                    }
                                )
                                .clipShape(Circle())

                            if !store.isGuestUser {
                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 34, height: 34)
                                        .overlay(
                                            Image(systemName: "pencil")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.primary)
                                        )
                                        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 6) {
                            Text(profileTitle)
                                .font(.system(size: 20, weight: .semibold))

                            if !store.isGuestUser {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundColor(.accentColor)
                            }
                        }

                        Text(profileSubtitle)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)

                    sectionCard {
                        NavigationLink(destination: AccountManagementSheet().environment(store)) {
                            navRow("gearshape.fill", "Account Management")
                        }
                        .buttonStyle(.plain)
                        divider()
                        row("lock.fill", "Security & Privacy") {
                            showSecuritySheet = true
                        }
                        divider()
                        row("slider.horizontal.3", "App Preferences") {
                            showPreferencesSheet = true
                        }
                    }

                    sectionCard {
                        row("plus.circle.fill", "Suggest new features")
                        divider()
                        row("info.circle.fill", "About TrueMate")
                    }

                    sectionCard {
                        row("square.and.arrow.up", "Share our app")
                        divider()
                        row("doc.fill", "Legal & Compliance")
                    }

                    sectionCard {
                        row("rectangle.portrait.and.arrow.right", "Log Out") {
                            store.shouldShowSignIn = true
                            store.signOut()
                        }
                    }

                    if store.isGuestUser {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Sign in to create posts, see suitability scores, and send message requests.")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)

                            Button {
                                store.shouldShowSignIn = true
                            } label: {
                                Text("Sign In")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.accentColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(14)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .cornerRadius(20)
                        .padding(.horizontal)
                    }
                }
                .padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showSecuritySheet) {
            SecurityPrivacySheet()
        }
        .sheet(isPresented: $showPreferencesSheet) {
            AppPreferencesSheet()
                .environment(store)
        }
        .onChange(of: selectedPhoto) { _, _ in
            Task {
                guard !store.isGuestUser else { return }
                if let item = selectedPhoto,
                   let data = try? await item.loadTransferable(type: Data.self) {
                    store.profile.avatarImageData = data
                }
            }
        }
    }

    var profileTitle: String {
        if store.isGuestUser {
            return "Guest User"
        }
        return store.profile.fullName.isEmpty ? "Your Profile" : store.profile.fullName
    }

    var profileSubtitle: String {
        if store.isGuestUser {
            return "Browse matches in guest mode"
        }
        return store.profile.email.isEmpty ? "Complete your details" : store.profile.email
    }

    func row(_ icon: String, _ title: String, action: (() -> Void)? = nil) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 22)

            Text(title)

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
        }
        .padding()
        .contentShape(Rectangle())
        .onTapGesture {
            action?()
        }
    }

    func navRow(_ icon: String, _ title: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 22)

            Text(title)

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
        }
        .padding()
    }

    func divider() -> some View {
        Divider().padding(.leading, 44)
    }

    func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(Color.white)
        .cornerRadius(18)
        .padding(.horizontal)
    }
}

struct AccountManagementSheet: View {

    @Environment(AppDataStore.self) private var store

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 20) {
                sectionCard {
                    NavigationLink(destination: PersonalInformationSheet().environment(store)) {
                        navRow("person.fill", "Personal Information")
                    }
                    .buttonStyle(.plain)
                    divider()
                    if store.isGuestUser {
                        row("house.fill", "Roommate Preferences") {
                            store.shouldShowSignIn = true
                        }
                    } else {
                        NavigationLink(destination: RoommatePreferencesSheet()) {
                            navRow("house.fill", "Roommate Preferences")
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()
            }
            .padding(.top)
        }
        .navigationTitle("Account Management")
        .navigationBarTitleDisplayMode(.inline)
    }

    func row(_ icon: String, _ title: String, action: (() -> Void)? = nil) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 22)
            Text(title)
            Spacer()
            Image(systemName: "chevron.right")
        }
        .padding()
        .onTapGesture { action?() }
    }

    func navRow(_ icon: String, _ title: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 22)
            Text(title)
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
        }
        .padding()
    }

    func divider() -> some View { Divider().padding(.leading, 44) }

    func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(Color.white)
        .cornerRadius(20)
        .padding(.horizontal)
    }

}

struct PersonalInformationSheet: View {

    @Environment(AppDataStore.self) private var store
    @Environment(\.dismiss) var dismiss
    @State private var isEditing = false

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 20) {
                VStack(spacing: 0) {
                    editableRow("Name", text: binding(\.fullName))
                    Divider()
                    editableRow("Email", text: binding(\.email))
                    Divider()
                    editableRow("Phone", text: binding(\.phone))
                    Divider()
                    editableRow("Age", text: binding(\.age))
                    Divider()
                    editableRow("Gender", text: genderBinding())
                    Divider()
                    editableRow("City", text: binding(\.city))
                }
                .padding()
                .background(Color.white)
                .cornerRadius(20)
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
        }
        .navigationTitle("Personal Information")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isEditing.toggle()
                } label: {
                    Image(systemName: isEditing ? "checkmark" : "pencil")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.accentColor)
                }
            }
        }
    }

    func editableRow(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title).foregroundColor(.secondary)
            Spacer()
            if isEditing {
                TextField(title, text: text)
                    .multilineTextAlignment(.trailing)
            } else {
                Text(text.wrappedValue.isEmpty ? "-" : text.wrappedValue)
            }
        }
        .padding(.vertical, 12)
    }

    func binding(_ keyPath: WritableKeyPath<UserProfile, String>) -> Binding<String> {
        Binding(
            get: { store.profile[keyPath: keyPath] },
            set: { store.profile[keyPath: keyPath] = $0 }
        )
    }

    func genderBinding() -> Binding<String> {
        Binding(
            get: { store.profile.gender.rawValue },
            set: { newValue in
                store.profile.gender = UserProfile.Gender(rawValue: newValue) ?? store.profile.gender
            }
        )
    }
}

struct SecurityPrivacySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var faceId = true
    @State private var profileVisibility = true

    var body: some View {
        settingsSheet(
            title: "Security & Privacy",
            rows: [
                AnyView(Toggle("Face ID Unlock", isOn: $faceId)),
                AnyView(Toggle("Public Profile Visibility", isOn: $profileVisibility))
            ],
            dismiss: dismiss
        )
    }
}

struct AppPreferencesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var notifications = true

    var body: some View {
        settingsSheet(
            title: "App Preferences",
            rows: [
                AnyView(Toggle("Notifications", isOn: $notifications))
            ],
            dismiss: dismiss
        )
    }
}

struct RoommatePreferencesSheet: View {
    @Environment(AppDataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLookingFor = "Room"
    @State private var state = "Uttar Pradesh"
    @State private var customState = ""
    @State private var city = "Greater Noida"
    @State private var customCity = ""
    @State private var range = 10.0
    @State private var budget = "₹8000-₹12000"
    @State private var customBudget = ""
    @State private var ageRange = "21-35"
    @State private var customAgeRange = ""
    @State private var moveIn = "Anytime"
    @State private var customMoveIn = ""
    @State private var stayDuration = "6 Months"
    @State private var customStayDuration = ""
    @State private var smoking = "Yes"
    @State private var cleaning = "Moderate"
    @State private var guests = "Frequently"
    @State private var morning = "Early Bird"
    @State private var lifestyle = "Quiet"
    @State private var dealBreaker = "Disorganized"
    @State private var responsibilities = "Flexible"
    @State private var rent = "Fixed"

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Looking for")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        Picker("", selection: $selectedLookingFor) {
                            Text("Room").tag("Room")
                            Text("Roommate").tag("Roommate")
                            Text("Both").tag("Both")
                        }
                        .pickerStyle(.segmented)
                    }
                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Location Preferences")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        menuRow("Preferred State", selection: $state, options: ["Uttar Pradesh", "Delhi", "Haryana", "Custom"])
                        if state == "Custom" {
                            TextField("Enter state", text: $customState)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .onChange(of: customState) { _, newValue in
                                    state = newValue
                                }
                        }
                        Divider()
                        menuRow("Preferred City", selection: $city, options: ["Greater Noida", "Noida", "Delhi", "Custom"])
                        if city == "Custom" {
                            TextField("Enter city", text: $customCity)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .onChange(of: customCity) { _, newValue in
                                    city = newValue
                                }
                        }
                    }
                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Search Radius")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        Slider(value: $range, in: 5...30, step: 5)
                            .tint(.accentColor)
                        Text("\(Int(range)) km")
                            .foregroundColor(.secondary)
                    }
                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Match Preferences")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        menuRow("Budget", selection: $budget, options: ["₹8000-₹12000", "₹12000-₹16000", "₹16000-₹22000", "Custom"])
                        if budget == "Custom" {
                            TextField("Enter custom budget", text: $customBudget)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                        Divider()
                        menuRow("Age Range", selection: $ageRange, options: ["21-35", "18-25", "25-35", "Custom"])
                        if ageRange == "Custom" {
                            TextField("Enter custom age range", text: $customAgeRange)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                        Divider()
                        menuRow("Move-in Date", selection: $moveIn, options: ["Anytime", "This Month", "Next Month", "Custom"])
                        if moveIn == "Custom" {
                            TextField("Enter move-in date", text: $customMoveIn)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .onChange(of: customMoveIn) { _, newValue in
                                    moveIn = newValue
                                }
                        }
                        Divider()
                        menuRow("Stay Duration", selection: $stayDuration, options: ["6 Months", "3 Months", "12 Months", "Custom"])
                        if stayDuration == "Custom" {
                            TextField("Enter stay duration", text: $customStayDuration)
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .onChange(of: customStayDuration) { _, newValue in
                                    stayDuration = newValue
                                }
                        }
                    }
                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Your Quiz Data")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        menuRow("Smoking", selection: quizBinding("Smoking", fallback: smoking), options: ["Yes", "No", "Occasional"])
                        Divider()
                        menuRow("Cleaning Habits", selection: quizBinding("Cleaning Habits", fallback: cleaning), options: ["Clean", "Moderate", "Relaxed"])
                        Divider()
                        menuRow("Guest Visits", selection: quizBinding("Guest Visits", fallback: guests), options: ["Rare", "Occasional", "Frequent"])
                        Divider()
                        menuRow("Morning Habits", selection: quizBinding("Morning Habits", fallback: morning), options: ["Early Bird", "Mid-day", "Night Owl"])
                        Divider()
                        menuRow("Home Lifestyle", selection: quizBinding("Home Lifestyle", fallback: lifestyle), options: ["Quiet", "Moderate", "Flexible"])
                        Divider()
                        menuRow("Deal Breaker", selection: quizBinding("Deal Breaker", fallback: dealBreaker), options: ["Disorganized", "Noise", "Guests", "Boundaries"])
                        Divider()
                        menuRow("Household Responsibilities", selection: quizBinding("Household Responsibilities", fallback: responsibilities), options: ["Fixed", "Flexible", "Independent"])
                        Divider()
                        menuRow("Rent Splitting", selection: quizBinding("Rent Splitting", fallback: rent), options: ["Fixed", "Equal", "Negotiable"])
                    }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(24)
                    .padding(.horizontal)

                    Spacer(minLength: 30)
                }
                .padding(.top)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("Preferences")
        .navigationBarTitleDisplayMode(.inline)
    }

    func menuRow(_ title: String, selection: Binding<String>, options: [String]) -> some View {
        HStack {
            Text(title)
            Spacer()
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection.wrappedValue = option
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(selection.wrappedValue)
                        .foregroundColor(.accentColor)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11))
                        .foregroundColor(.accentColor)
                }
            }
        }
        .padding(.vertical, 8)
    }

    func quizBinding(_ key: String, fallback: String) -> Binding<String> {
        Binding(
            get: { store.profile.quizAnswers[key] ?? fallback },
            set: { store.profile.quizAnswers[key] = $0 }
        )
    }
}

private func settingsSheet(title: String, rows: [AnyView], dismiss: DismissAction) -> some View {
    ZStack {
        Color(.systemGray6).ignoresSafeArea()

        VStack(spacing: 20) {
            HStack {
                Button { dismiss() } label: {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 36, height: 36)
                        .overlay(Image(systemName: "xmark"))
                }

                Spacer()
                Text(title).font(.headline)
                Spacer()

                Circle().opacity(0).frame(width: 36, height: 36)
            }
            .padding(.horizontal)

            VStack(spacing: 0) {
                ForEach(rows.indices, id: \.self) { index in
                    rows[index]
                        .padding()
                    if index != rows.count - 1 {
                        Divider()
                    }
                }
            }
            .background(Color.white)
            .cornerRadius(20)
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top)
    }
}

#Preview {
    NavigationStack {
        ProfileView2()
            .environment(AppDataStore())
    }
}
