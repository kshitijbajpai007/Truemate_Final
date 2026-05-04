import SwiftUI
import PhotosUI

struct CreatePostView2: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store
    @Binding var userData: UserRequirement?

    @State private var flatName = ""
    @State private var description = ""
    @State private var addressLine = ""
    @State private var landmark = ""
    @State private var state = ""
    @State private var city = ""
    @State private var postalCode = ""
    @State private var budget = ""
    @State private var flatType = "2 BHK"
    @State private var customFlatType = ""
    @State private var furnishing = "Semi-furnished"
    @State private var customFurnishing = ""
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []
    @State private var selectedImageData: [Data] = []
    @State private var hasLocationPermission = false
    @State private var showLocationAlert = false
    @State private var pendingLocationAction: PendingLocationAction? = nil

    enum PendingLocationAction {
        case createPost
        case fillLocation
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 36)
                        .background(Color.white)
                        .clipShape(Circle())
                }

                Spacer()

                Text("Create Post")
                    .font(.system(size: 18, weight: .semibold))

                Spacer()

                Button {
                    if needsLocationPermission {
                        pendingLocationAction = .createPost
                        showLocationAlert = true
                    } else {
                        let requirement = UserRequirement(
                            state: state,
                            city: city,
                            budget: budget,
                            flatName: flatName,
                            flatType: resolvedFlatType,
                            furnishing: resolvedFurnishing,
                            description: description,
                            addressLine: addressLine,
                            landmark: landmark,
                            postalCode: postalCode,
                            imageDataList: selectedImageData
                        )
                        userData = requirement
                        store.userRequirement = requirement
                        store.saveUserRequirement(requirement, flow: .listings)
                        Task { await store.syncListingToSupabase() }
                        dismiss()
                    }
                } label: {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.accentColor)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            ScrollView {
                VStack(spacing: 18) {
                    requiredSectionTitle("Co-living space Details")
                    formCard {
                        formField("Space Name *", text: $flatName)
                        formDivider()
                        pickerField("Space Type *", selection: $flatType, options: ["1 RK", "1 BHK", "2 BHK", "3 BHK", "Studio", "PG", "Custom"])
                        if flatType == "Custom" {
                            formDivider()
                            formField("Custom Flat Type *", text: $customFlatType)
                        }
                        formDivider()
                        pickerField("Furnishing *", selection: $furnishing, options: ["Unfurnished", "Semi-furnished", "Fully furnished", "Custom"])
                        if furnishing == "Custom" {
                            formDivider()
                            formField("Custom Furnishing *", text: $customFurnishing)
                        }
                        formDivider()
                        formField("Description *", text: $description)
                    }

                    requiredSectionTitle("Address")
                    formCard {
                        formField("Address Line *", text: $addressLine)
                        formDivider()
                        formField("Landmark", text: $landmark)
                        formDivider()
                        formField("City *", text: $city)
                        formDivider()
                        formField("State *", text: $state)
                        formDivider()
                        formField("Postal Code *", text: $postalCode)
                    }

                    Text("Note: The location of the co-living space you live in will be verified using geotagging when you create a post.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 20)

                    requiredSectionTitle("Rent")
                    formCard {
                        formField("Monthly Rent *", text: $budget)
                    }

                    requiredSectionTitle("Flat Photos")
                    VStack(alignment: .leading, spacing: 12) {
                        PhotosPicker(selection: $selectedItems, maxSelectionCount: 12, matching: .images) {
                            Text("Upload flat images")
                                .foregroundColor(.accentColor)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.white)
                                .cornerRadius(16)
                        }

                        if !selectedImages.isEmpty {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(selectedImages.indices, id: \.self) { index in
                                    Image(uiImage: selectedImages[index])
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 90)
                                        .clipped()
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 12)
            }
            .background(Color(.systemGray6))
        }
        .background(Color(.systemGray6))
        .toolbar(.hidden, for: .navigationBar)
                .alert("Allow Location Access?", isPresented: $showLocationAlert) {
            Button("Not Now", role: .cancel) {
                pendingLocationAction = nil
            }
            Button("Allow") {
                hasLocationPermission = true
                // Simple demo behavior: fill a believable location after permission is granted.
                if addressLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    addressLine = "Sector 62"
                }
                if city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    city = "Noida"
                }
                if state.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    state = "Uttar Pradesh"
                }
                if postalCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    postalCode = "201301"
                }

                if pendingLocationAction == .createPost {
                    let requirement = UserRequirement(
                        state: state,
                        city: city,
                        budget: budget,
                        flatName: flatName,
                        flatType: resolvedFlatType,
                        furnishing: resolvedFurnishing,
                        description: description,
                        addressLine: addressLine,
                        landmark: landmark,
                        postalCode: postalCode,
                        imageDataList: selectedImageData
                    )
                    userData = requirement
                    store.userRequirement = requirement
                    store.saveUserRequirement(requirement, flow: .listings)
                    Task { await store.syncListingToSupabase() }
                    dismiss()
                }
                pendingLocationAction = nil
            }
        } message: {
            Text("To verify your post and show accurate matches nearby, we need your location while creating the post.")
        }
        .onChange(of: selectedItems) { _, _ in
            Task {
                selectedImages.removeAll()
                selectedImageData.removeAll()
                for item in selectedItems {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        selectedImages.append(image)
                        selectedImageData.append(data)
                    }
                }
            }
        }
    }

    var needsLocationPermission: Bool {
        // Ask once when trying to create a post if we haven't granted permission yet.
        !hasLocationPermission &&
        (
            addressLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            state.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            postalCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
    }

    var resolvedFlatType: String {
        flatType == "Custom" ? customFlatType.trimmingCharacters(in: .whitespacesAndNewlines) : flatType
    }

    var resolvedFurnishing: String {
        furnishing == "Custom" ? customFurnishing.trimmingCharacters(in: .whitespacesAndNewlines) : furnishing
    }
}

private func requiredSectionTitle(_ text: String) -> some View {
    Text(text)
        .font(.system(size: 15, weight: .semibold))
        .foregroundColor(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
}

private func formCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    VStack(spacing: 0) {
        content()
    }
    .background(Color.white)
    .cornerRadius(18)
    .padding(.horizontal, 20)
}

private func formField(_ title: String, text: Binding<String>) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.secondary)
        TextField("Enter \(title.replacingOccurrences(of: " *", with: "").lowercased())", text: text, axis: .vertical)
    }
    .padding()
}

private func formDivider() -> some View {
    Divider()
}

private func pickerField(_ title: String, selection: Binding<String>, options: [String]) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.secondary)

        Menu {
            ForEach(options, id: \.self) { opt in
                Button(opt) { selection.wrappedValue = opt }
            }
        } label: {
            HStack {
                Text(selection.wrappedValue)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.down")
                    .foregroundColor(.secondary)
            }
            .padding(10)
            .background(Color(.systemGray6))
            .cornerRadius(10)
        }
    }
    .padding()
}

#Preview {
    NavigationStack {
        CreatePostView2(userData: .constant(nil))
    }
}
