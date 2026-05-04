import SwiftUI

struct OnboardingChoiceView: View {

    var onSelect: (AppFlow) -> Void   

    var body: some View {

        NavigationStack {

            ZStack {
                Color(.systemGray6).ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {

                    Spacer().frame(height: 140)

                    Text("What are you\nlooking for?")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(Color(red: 0.18, green: 0.35, blue: 0.95))
                        .lineSpacing(4)

                    Text("We want to know if you are\nlooking for a co-living space or\nflatmate?")
                        .font(.system(size: 16))
                        .foregroundColor(.black.opacity(0.8))
                        .padding(.top, 12)
                        .lineSpacing(3)

                    Spacer().frame(height: 200)

                    HStack(spacing: 28) {

                        
                        Button {
                            onSelect(.listings)
                        } label: {
                            Text("Co-living Space")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                                .frame(height: 48)
                                .frame(maxWidth: .infinity)
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.25, green: 0.38, blue: 0.98),
                                            Color(red: 0.17, green: 0.30, blue: 0.90)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .cornerRadius(26)
                        }

                        
                        Button {
                            onSelect(.flatmates)                           } label: {
                            Text("Flatmates")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                                .frame(height: 48)
                                .frame(maxWidth: .infinity)
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.25, green: 0.38, blue: 0.98),
                                            Color(red: 0.17, green: 0.30, blue: 0.90)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .cornerRadius(26)
                        }
                    }

                    Spacer()
                }
                .padding(.horizontal, 28)
            }
        }
    }
}

struct OnboardingIntroView: View {

    var onNext: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6).ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer().frame(height: 90)

                    Image("TruemateLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 84)
                        .padding(.horizontal, 28)

                    Spacer()

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Find your room, flatmate, and new beginning in one place.")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)

                        Text("We’ll guide you through a quick setup so your account, preferences, and first listing are all saved under your profile.")
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.85))
                            .lineSpacing(3)

                        Spacer()

                        HStack {
                            Text("Welcome")
                                .foregroundColor(.white)
                                .underline()

                            Spacer()

                            Button {
                                onNext()
                            } label: {
                                Text("Next")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 28)
                                    .padding(.vertical, 12)
                                    .background(Color.white)
                                    .cornerRadius(24)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 28)
                    .padding(.bottom, 30)
                    .frame(maxWidth: .infinity, minHeight: 420, alignment: .topLeading)
                    .background(Color.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
                    .ignoresSafeArea(edges: .bottom)
                }
            }
        }
    }
}
