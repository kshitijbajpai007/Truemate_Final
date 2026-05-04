import SwiftUI

struct SuitabilityDetailsView2: View {
    @Environment(\.dismiss) private var dismiss

    var name: String
    var data: SuitabilityData

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button { dismiss() } label: {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 36, height: 36)
                            .overlay(Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)))
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                VStack(spacing: 6) {
                    Text("Suitability Details").font(.system(size: 26, weight: .bold))
                    Text("How well you and \(name) align as flatmates")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(icon: "checkmark.circle.fill", text: "Potential Matches", color: .green)
                    VStack(spacing: 0) {
                        ForEach(data.matches.indices, id: \.self) { index in
                            ItemRow(data.matches[index])
                            if index != data.matches.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(18)
                }
                .padding(.horizontal, 20)

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(icon: "exclamationmark.triangle.fill", text: "Potential Mismatches", color: .orange)
                    VStack(spacing: 0) {
                        ForEach(data.mismatches.indices, id: \.self) { index in
                            ItemRow(data.mismatches[index])
                            if index != data.mismatches.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(18)
                }
                .padding(.horizontal, 20)

                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct SectionHeader: View {
    var icon: String
    var text: String
    var color: Color
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(text)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(color)
        }
    }
}

struct ItemRow: View {
    var text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        HStack {
            Text(text).font(.system(size: 15))
            Spacer()
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    NavigationStack {
        SuitabilityDetailsView2(
            name: "Pranjal Mishra",
            data: SuitabilityData(percent: 60, matches: ["Budget"], mismatches: ["Guests", "Cleaning", "Late calls"])
        )
    }
}
