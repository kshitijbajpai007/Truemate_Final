import SwiftUI

struct AllListingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppDataStore.self) private var store
    @State private var selectedTab = 0
    @State private var searchText = ""
    @State private var showFilters = false
    @State private var minSuitability = 0
    @State private var maxBudget = 999999
    @State private var cityFilter = "Any"
    @State private var sortFilter = "Recommended"

    var body: some View {
        VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                    Circle()
                        .fill(.thinMaterial)
                        .frame(width: 36, height: 36)
                        .overlay(Image(systemName: "chevron.left"))
                }

                    Spacer()

                    Text("All listings")
                        .font(.headline)

                    Spacer()

                    Button {
                        showFilters = true
                    } label: {
                        Circle()
                            .fill(.thinMaterial)
                            .frame(width: 36, height: 36)
                            .overlay(Image(systemName: "line.3.horizontal.decrease.circle"))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)

            Picker("", selection: $selectedTab) {
                Text("Recommended").tag(0)
                Text("Saved").tag(1)
            }
            .pickerStyle(.segmented)
            .tint(.accentColor)
            .padding(.horizontal, 20)

            if filteredListings.isEmpty && selectedTab == 1 {
                VStack(spacing: 12) {
                    Image(systemName: "bookmark")
                        .font(.system(size: 44))
                        .foregroundColor(.black)
                        .padding(.bottom, 8)

                    Text("Your saved listings will appear here")
                        .font(.system(size: 18, weight: .semibold))

                    Text("This section keeps track of the listings you choose to save.\nBrowse through Recommended tab and tap the heart icon on the ones you like they'll be waiting for you here.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.horizontal, 30)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(filteredListings) { item in
                            NavigationLink(destination: ProfileDetailView(name: item.title)) {
                                ListingCardView(
                                    item: item,
                                    onHeartTap: {
                                        store.toggleSaveListing(item)
                                    }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
            }

            Spacer()
        }
        .background(Color(.systemGray6))
        .toolbar(.hidden, for: .navigationBar)
        .searchable(text: $searchText, prompt: "Search listings")
        .sheet(isPresented: $showFilters) {
            NavigationStack {
                Form {
                    Section("City") {
                        Picker("City", selection: $cityFilter) {
                            Text("Any").tag("Any")
                            Text("Greater Noida").tag("Greater Noida")
                            Text("Dwarka").tag("Dwarka")
                            Text("RK Puram").tag("RK Puram")
                            Text("Noida").tag("Noida")
                            Text("Gurgaon").tag("Gurgaon")
                        }
                    }

                    Section("Minimum Suitability") {
                        Slider(value: Binding(get: { Double(minSuitability) }, set: { minSuitability = Int($0) }), in: 0...100, step: 5)
                        Text("\(minSuitability)% and above")
                            .foregroundStyle(.secondary)
                    }

                    Section("Max Budget") {
                        TextField("e.g. 15000", text: Binding(
                            get: { maxBudget == 999999 ? "" : String(maxBudget) },
                            set: { maxBudget = Int($0) ?? 999999 }
                        ))
                        .keyboardType(.numberPad)
                    }

                    Section("Sort by") {
                        Picker("Sort by", selection: $sortFilter) {
                            Text("Recommended").tag("Recommended")
                            Text("Newest").tag("Newest")
                            Text("Budget").tag("Budget")
                            Text("Suitability").tag("Suitability")
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Filters")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            showFilters = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Apply") {
                            showFilters = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    var filteredListings: [ListingItem] {
        let base0 = selectedTab == 0 ? store.recommendedListings(limit: 6) : store.listings.filter { $0.isSaved }
        let cityFiltered = base0.filter { cityFilter == "Any" || $0.location.localizedCaseInsensitiveContains(cityFilter) }
        let base = cityFiltered.filter { $0.match >= minSuitability }

        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return sortListings(base.filter { listingMonthlyBudget($0) <= maxBudget })
        }

        return sortListings(base.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
            || $0.location.localizedCaseInsensitiveContains(searchText)
            || $0.name.localizedCaseInsensitiveContains(searchText)
        }.filter { listingMonthlyBudget($0) <= maxBudget })
    }

    func listingMonthlyBudget(_ item: ListingItem) -> Int {
        let digits = item.price.filter { $0.isNumber }
        return Int(digits) ?? 0
    }

    func sortListings(_ items: [ListingItem]) -> [ListingItem] {
        switch sortFilter {
        case "Budget":
            return items.sorted { listingMonthlyBudget($0) < listingMonthlyBudget($1) }
        case "Suitability":
            return items.sorted { $0.match > $1.match }
        case "Newest":
            return items.sorted { $0.time > $1.time }
        default:
            return items
        }
    }
}

struct ListingCardView: View {
    @Environment(AppDataStore.self) private var store
    let item: ListingItem
    var onHeartTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 70, height: 70)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))

                    Spacer()

                    if item.requestSent {
                        Text("Request sent +")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundColor(.accentColor)
                            .clipShape(Capsule())
                    }

                    Button(action: onHeartTap) {
                        Image(systemName: item.isSaved ? "heart.fill" : "heart")
                            .foregroundColor(item.isSaved ? .red : .gray)
                    }
                }
                .buttonStyle(.plain)

                Text(item.location)
                    .foregroundColor(.gray)

                if !store.isGuestUser && store.listingRequirement != nil {
                    Text("\(item.match)% Suitability")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(item.match >= 70 ? Color.green.opacity(0.15) : item.match >= 45 ? Color.orange.opacity(0.15) : Color.red.opacity(0.15))
                        .foregroundColor(item.match >= 70 ? .green : item.match >= 45 ? .orange : .red)
                        .cornerRadius(8)
                }

                HStack {
                    Text(item.price)
                    Spacer()
                    Text(item.time)
                        .foregroundColor(.gray)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(18)
    }
}

#Preview {
    NavigationStack {
        AllListingsView()
            .environment(AppDataStore())
    }
}
