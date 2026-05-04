import SwiftUI
import PhotosUI
import UIKit

struct ProfileSetupView2: View {
    
    @Environment(AppDataStore.self) private var store
    var onContinue: () -> Void
    @State private var showValidationAlert = false
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var selectedUIImage: UIImage? = nil
    @State private var genderSelection = "Male"
    @State private var customGender = ""
    @State private var occupationSelection = "Student"
    @State private var customOccupation = ""
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Complete all fields to build trust. If you leave fields empty, you will not get a verified badge and other users may trust your profile less.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                        
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            VStack(spacing: 10) {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 100, height: 100)
                                    .overlay(
                                        Group {
                                            if let uiImage = selectedUIImage {
                                                Image(uiImage: uiImage)
                                                    .resizable()
                                                    .scaledToFill()
                                            } else {
                                                Image(systemName: "camera")
                                                    .font(.system(size: 22))
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    )
                                    .clipShape(Circle())
                                
                                Text("Add Profile Photo")
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 25)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)
                    
                    Text("Personal Information")
                        .font(.system(size: 18, weight: .medium))
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        requiredField("Full Name", text: profileBinding(\.fullName))
                        Divider()
                        requiredField("Email", text: profileBinding(\.email))
                        Divider()
                        requiredField("Phone Number", text: phoneBinding)
                        Divider()
                        requiredField("Age", text: profileBinding(\.age))
                        Divider()
                        genderPickerRow()
                        Divider()
                        occupationPickerRow()
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)
                    
                    Button {} label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.shield")
                            Text("Verify Aadhaar via DigiLocker")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(16)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    }
                    .padding(.horizontal)
                    
                    Button {
                        if canContinue {
                            onContinue()
                        } else {
                            showValidationAlert = true
                        }
                    } label: {
                        Text("Continue")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canContinue ? Color.accentColor : Color.gray.opacity(0.4))
                            .cornerRadius(16)
                    }
                    .disabled(!canContinue)
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
                .padding(.top)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profile Setup")
            .navigationBarTitleDisplayMode(.large)
            .alert("All fields are mandatory", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Please enter all required fields before continuing.")
            }
            .onAppear {
                genderSelection = store.profile.gender.rawValue
                if genderSelection == UserProfile.Gender.other.rawValue {
                    customGender = genderSelection
                }
                
                let occupationOptions = ["Student", "Working", "Freelancer"]
                if store.profile.occupation.isEmpty {
                    store.profile.occupation = occupationSelection
                } else if occupationOptions.contains(store.profile.occupation) {
                    occupationSelection = store.profile.occupation
                } else {
                    occupationSelection = "Custom"
                    customOccupation = store.profile.occupation
                }
            }
        .onChange(of: selectedPhoto) { _, _ in
            Task {
                if let item = selectedPhoto,
                   let data = try? await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    selectedUIImage = uiImage
                    store.profile.avatarImageData = data
                }
            }
        }
    }
    }

    var phoneBinding: Binding<String> {
        Binding(
            get: { store.profile.phone },
                set: { newValue in
                    let digitsOnly = newValue.filter { $0.isNumber }
                    store.profile.phone = String(digitsOnly.prefix(10))
                }
            )
        }
        
        var canContinue: Bool {
            !store.profile.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !store.profile.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !store.profile.phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !store.profile.age.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !store.profile.gender.rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !store.profile.occupation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            (genderSelection != "Custom" || !customGender.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) &&
            (occupationSelection != "Custom" || !customOccupation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        
        func requiredField(_ placeholder: String, text: Binding<String>) -> some View {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(placeholder) *")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                
                TextField("Enter \(placeholder.lowercased())", text: text)
                    .textInputAutocapitalization(.words)
            }
            .padding(.vertical, 12)
        }
        
        func genderPickerRow() -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text("Gender *")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                
                ZStack(alignment: .leading) {
                    Picker("", selection: $genderSelection) {
                        Text("Male").tag("Male")
                        Text("Female").tag("Female")
                        Text("Prefer not to say").tag("Prefer not to say")
                        Text("Custom").tag("Custom")
                    }
                    .pickerStyle(.menu)
                    .tint(.accentColor)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .opacity(0.02)
                    
                    HStack(spacing: 6) {
                        Text(genderSelection)
                            .foregroundColor(.primary)
                        Image(systemName: "chevron.up.chevron.down")
                            .foregroundColor(.accentColor)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
                .onChange(of: genderSelection) { _, newValue in
                    if newValue == "Custom" {
                        store.profile.gender = .other
                    } else {
                        store.profile.gender = UserProfile.Gender(rawValue: newValue) ?? .male
                    }
                }
                
                if genderSelection == "Custom" {
                    TextField("Enter gender", text: $customGender)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                        .onChange(of: customGender) { _, _ in
                            store.profile.gender = .other
                        }
                }
            }
            .padding(.vertical, 10)
        }
        
        func occupationPickerRow() -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text("Occupation *")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                
                ZStack(alignment: .leading) {
                    Picker("", selection: $occupationSelection) {
                        Text("Student").tag("Student")
                        Text("Working").tag("Working")
                        Text("Freelancer").tag("Freelancer")
                        Text("Custom").tag("Custom")
                    }
                    .pickerStyle(.menu)
                    .tint(.accentColor)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .opacity(0.02)
                    
                    HStack(spacing: 6) {
                        Text(occupationSelection == "Custom" ? "Custom" : occupationSelection)
                            .foregroundColor(.primary)
                        Image(systemName: "chevron.up.chevron.down")
                            .foregroundColor(.accentColor)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
                .onChange(of: occupationSelection) { _, newValue in
                    if newValue == "Custom" {
                        store.profile.occupation = ""
                    } else {
                        store.profile.occupation = newValue
                    }
                }
                
                if occupationSelection == "Custom" {
                    TextField("Enter occupation", text: $customOccupation)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                        .onChange(of: customOccupation) { _, _ in
                            store.profile.occupation = customOccupation
                        }
                }
            }
            .padding(.vertical, 10)
        }
        
        func profileBinding(_ keyPath: WritableKeyPath<UserProfile, String>) -> Binding<String> {
            Binding(
                get: { store.profile[keyPath: keyPath] },
                set: { store.profile[keyPath: keyPath] = $0 }
            )
        }
    }
