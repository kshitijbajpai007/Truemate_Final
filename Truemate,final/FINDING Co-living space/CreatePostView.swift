import SwiftUI

struct CreatePostScreen: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store
    @Binding var userData: ListingRequirement?

    @State private var propertyType = "Apartment"
    @State private var roomType = "Single"
    @State private var budget = ""
    @State private var state = ""
    @State private var city = ""
    @State private var preferredArea = ""
    @State private var moveInDate = "Anytime"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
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
                    let requirement = ListingRequirement(
                        property: "\(propertyType) \(roomType)",
                        state: state,
                        city: city,
                        budget: budget,
                        area: preferredArea,
                        moveIn: moveInDate
                    )
                    userData = requirement
                    store.listingRequirement = requirement
                    store.saveListingRequirement(requirement, flow: .flatmates)
                    Task { await store.syncListingToSupabase() }
                    dismiss()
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

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    SectionTitle("Co-living space preference")
                    formBox {
                        PickerRow(title: "Space Type *", selection: $propertyType, options: ["Apartment", "Villa", "PG"])
                        Divider()
                        PickerRow(title: "Occupancy Type *", selection: $roomType, options: ["Single", "Double", "Shared"])
                    }

                    SectionTitle("Preferred Location")
                    formBox {
                        fieldRow("Preferred State *", text: $state)
                        Divider()
                        fieldRow("Preferred City *", text: $city)
                        Divider()
                        fieldRow("Preferred Area *", text: $preferredArea)
                    }

                    SectionTitle("Match Preferences")
                    formBox {
                        fieldRow("Budget *", text: $budget)
                        Divider()
                        fieldRow("Move-in Date *", text: $moveInDate)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(Color(.systemGray6))
        }
        .background(Color(.systemGray6))
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct SectionTitle: View {
    var text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.secondary)
            .padding(.horizontal, 20)
    }
}

struct PickerRow: View {
    var title: String
    @Binding var selection: String
    var options: [String]

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Picker("", selection: $selection) {
                ForEach(options, id: \.self) {
                    Text($0)
                }
            }
            .pickerStyle(.menu)
            .tint(.accentColor)
        }
        .padding()
    }
}

private func formBox<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    VStack(spacing: 0) {
        content()
    }
    .background(Color.white)
    .cornerRadius(18)
    .padding(.horizontal, 20)
}

private func fieldRow(_ title: String, text: Binding<String>) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.secondary)
        TextField("Enter \(title.replacingOccurrences(of: " *", with: "").lowercased())", text: text)
    }
    .padding()
}

#Preview {
    NavigationStack {
        CreatePostScreen(userData: .constant(nil))
    }
}
