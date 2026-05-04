import SwiftUI

struct AllFlatmatesView: View {

    @Environment(AppDataStore.self) private var store
    @State private var selectedTab = 0
    @State private var showFilters = false
    @State private var cityFilter = "Any"
    @State private var minMatch = 0
    @State private var maxBudget = 999999

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 16) {
                HStack {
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
                .padding(.top, 8)

                Picker("", selection: $selectedTab) {
                    Text("Recommended").tag(0)
                    Text("Saved").tag(1)
                }
                .pickerStyle(.segmented)
                .tint(.accentColor)
                .padding(.horizontal, 20)

                if filteredFlatmates.isEmpty && selectedTab == 1 {
                    VStack(spacing: 12) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 44))
                            .foregroundColor(.black)
                            .padding(.bottom, 8)

                        Text("Your saved listings will appear here")
                            .font(.system(size: 18, weight: .semibold))

                        Text("This section keeps track of the profiles you choose to save.\nBrowse through Recommended flatmates tab and tap the save icon on the ones that match your vibe they'll be waiting for you here.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                            .padding(.horizontal, 30)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            ForEach(filteredFlatmates) { flatmate in
                                NavigationLink(destination: ProfileDetailView2(name: flatmate.name)) {
                                    FlatmateCard(
                                        flatmate: flatmate,
                                        onHeartTap: {
                                            store.toggleSave(flatmate)
                                        }
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                    }
                }
            }
            .padding(.top)
        }
        .navigationTitle("All flatmates")
        .navigationBarTitleDisplayMode(.inline)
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

                    Section("Minimum Match") {
                        Slider(value: Binding(get: { Double(minMatch) }, set: { minMatch = Int($0) }), in: 0...100, step: 5)
                        Text("\(minMatch)% and above")
                            .foregroundStyle(.secondary)
                    }

                    Section("Max Budget") {
                        TextField("e.g. 15000", text: Binding(
                            get: { maxBudget == 999999 ? "" : String(maxBudget) },
                            set: { maxBudget = Int($0) ?? 999999 }
                        ))
                        .keyboardType(.numberPad)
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

    var filteredFlatmates: [Flatmate] {
        let base = selectedTab == 0 ? store.recommendedFlatmates(limit: 6) : store.flatmates.filter { $0.isSaved }
        let cityFiltered = base.filter { cityFilter == "Any" || $0.location.localizedCaseInsensitiveContains(cityFilter) }
        return cityFiltered
            .filter { $0.match >= minMatch }
            .filter { flatmateBudget($0) <= maxBudget }
    }

    func flatmateBudget(_ item: Flatmate) -> Int {
        let digits = item.price.filter { $0.isNumber }
        return Int(digits) ?? 0
    }
}

struct FlatmateCard: View {
    @Environment(AppDataStore.self) private var store

    var flatmate: Flatmate
    var onHeartTap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.gray.opacity(0.25))
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(flatmate.name)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(1)

                    if flatmate.requestSent {
                        Text("Request sent +")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundColor(.accentColor)
                            .clipShape(Capsule())
                    }

                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.accentColor)
                        .font(.system(size: 13))

                    Spacer()

                    if !store.isGuestUser && store.userRequirement != nil {
                        Text("\(flatmate.match)% Match")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(flatmate.matchColor)
                            .cornerRadius(12)
                            .lineLimit(1)
                    }
                }

                Text(flatmate.subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 12))
                        Text(flatmate.location)
                            .font(.system(size: 13))
                    }
                    .foregroundColor(.secondary)

                    Spacer()

                    Text(flatmate.price)
                        .font(.system(size: 13, weight: .medium))
                }
            }

            Button(action: onHeartTap) {
                Image(systemName: flatmate.isSaved ? "heart.fill" : "heart")
                    .foregroundColor(flatmate.isSaved ? .red : .gray)
                    .padding(8)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
    }
}

#Preview {
    NavigationStack {
        AllFlatmatesView()
            .environment(AppDataStore())
    }
}
