import SwiftUI

struct SuitabilityDetailsView: View {

    @Environment(\.dismiss) private var dismiss

    var title: String
    var data: SuitabilityData

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack {
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(width: 36, height: 36)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.05), radius: 4)
                    }

                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        VStack(spacing: 6) {
                            Text("Suitability Details")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.black)

                            Text("How well you and \(title) align")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                        }
                        .padding(.top, 10)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("Potential Matches")
                                    .foregroundColor(.green)
                                    .font(.system(size: 16, weight: .semibold))
                            }

                            CardView(items: data.matches)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                Text("Potential Mismatches")
                                    .foregroundColor(.orange)
                                    .font(.system(size: 16, weight: .semibold))
                            }

                            CardView(items: data.mismatches)
                        }

                        Spacer(minLength: 30)
                    }
                    .padding(.horizontal)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

struct CardView: View {
    let items: [String]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                VStack(spacing: 0) {
                    HStack {
                        Text(items[index])
                            .font(.system(size: 16))
                            .foregroundColor(.black)

                        Spacer()
                    }
                    .padding(.vertical, 14)

                    if index != items.count - 1 {
                        Divider()
                            .background(Color.gray.opacity(0.3))
                    }
                }
                .padding(.horizontal)
            }
        }
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

#Preview {
    NavigationStack {
        SuitabilityDetailsView(
            title: "Private Room in Sector 62",
            data: SuitabilityData(percent: 60, matches: ["Budget", "Move-in timeline"], mismatches: ["Guests", "Cleaning", "Late calls"])
        )
    }
}
