import SwiftUI

private let truemateBlue = Color(red: 0.18, green: 0.31, blue: 0.96)

struct PersonalityQuizView: View {

    @Environment(AppDataStore.self) private var store
    var onFinish: () -> Void

    @State private var showIntro = true
    @State private var currentIndex = 0
    @State private var selectedOption: String? = nil

    var currentQuestion: QuizQuestion {
        store.quizQuestions[currentIndex]
    }

    var progress: Double {
        Double(currentIndex + 1) / Double(store.quizQuestions.count)
    }

    var body: some View {
        if showIntro {
            QuizIntroView {
                showIntro = false
            }
        } else {
            ZStack {
                Color(.systemBackground).ignoresSafeArea()

                VStack(alignment: .leading) {
                    segmentedProgress
                        .padding(.horizontal, 20)
                        .padding(.top, 10)

                    Spacer().frame(height: 28)

                    Text(currentQuestion.question)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(truemateBlue)
                        .padding(.horizontal, 20)

                    Spacer().frame(height: 40)

                    VStack(spacing: 12) {
                        ForEach(currentQuestion.options, id: \.self) { option in
                            OptionRow(
                                text: option,
                                isSelected: selectedOption == option
                            ) {
                                selectedOption = option
                            }
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer()

                    HStack {
                        if currentIndex > 0 {
                            Button {
                                goPrevious()
                            } label: {
                                Text("Previous")
                                    .foregroundColor(truemateBlue)
                                    .frame(width: 110, height: 42)
                                    .background(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 22)
                                            .stroke(truemateBlue, lineWidth: 1)
                                    )
                                    .cornerRadius(22)
                            }
                        } else {
                            Spacer().frame(width: 110, height: 42)
                        }

                        Spacer()

                        Button {
                            goNext()
                        } label: {
                            Text(currentIndex == store.quizQuestions.count - 1 ? "Finish" : "Next")
                                .foregroundColor(.white)
                                .frame(width: 110, height: 42)
                                .background(truemateBlue)
                                .cornerRadius(22)
                        }
                        .disabled(selectedOption == nil)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
        }
    }

    var segmentedProgress: some View {
        HStack(spacing: 6) {
            ForEach(store.quizQuestions.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 999)
                    .fill(index < currentIndex ? truemateBlue : Color(.systemGray5))
                    .frame(height: 8)
            }
        }
    }

    func goNext() {
        guard let answer = selectedOption else { return }
        store.saveQuizAnswer(question: currentQuestion, answer: compactAnswer(for: currentQuestion.key, option: answer))

        if currentIndex < store.quizQuestions.count - 1 {
            currentIndex += 1
            selectedOption = nil
        } else {
            onFinish()
        }
    }

    func goPrevious() {
        if currentIndex > 0 {
            currentIndex -= 1
            selectedOption = store.profile.quizAnswers[currentQuestion.key]
        }
    }

    func compactAnswer(for key: String, option: String) -> String {
        switch key {
        case "Home Lifestyle":
            return option.contains("quiet") ? "Quiet" : option.contains("noise") ? "Moderate" : option.contains("sleep") ? "Flexible" : "Headphones"
        case "Morning Habits":
            return option.contains("Early") ? "Early Bird" : option.contains("Mid-day") ? "Mid-day" : option.contains("Night") ? "Night Owl" : "Flexible"
        case "Cleaning Habits":
            return option.contains("Very") ? "Clean" : option.contains("Moderately") ? "Moderate" : option.contains("when needed") ? "Flexible" : "Relaxed"
        case "Guest Visits":
            return option.contains("no guests") ? "Rare" : option.contains("Occasionally") ? "Occasional" : option.contains("weekends") ? "Weekends" : "Frequent"
        case "Deal Breaker":
            return option.contains("Loud") ? "Noise" : option.contains("Dirty") ? "Disorganized" : option.contains("Borrowing") ? "Boundaries" : "Guests"
        case "Household Responsibilities":
            return option.contains("Fixed") ? "Fixed" : option.contains("Flexible") ? "Flexible" : option.contains("go") ? "Independent" : "Own Space"
        case "Rent Splitting":
            return option.contains("Equal") ? "Equal" : option.contains("room size") ? "Room Size" : option.contains("usage") ? "Negotiable" : "Discussion"
        case "Communication":
            return option.contains("rules") ? "Structured" : option.contains("Calm") ? "Calm" : option.contains("Direct") ? "Direct" : "Minimal"
        default:
            return option
        }
    }
}

struct QuizIntroView: View {
    var onStart: () -> Void

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack {
                Spacer().frame(height: 80)

                Image("TruemateLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 80)
                    .padding(.horizontal, 18)

                Spacer()

        VStack(alignment: .leading, spacing: 16) {
                    Text("Tell me your vibe and I'll match the tone")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.white)

                    Text("This short quiz helps us generate your\nsuitability score and match you more accurately.")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                        .lineSpacing(2)

                    Spacer()

                    HStack {
                        Text("Back")
                            .foregroundColor(.white)
                            .underline()

                        Spacer()

                        Button {
                            onStart()
                        } label: {
                            Text("Get Started")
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
                .background(truemateBlue)
                .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
                .ignoresSafeArea(edges: .bottom)
            }
        }
    }
}

struct OptionRow: View {

    var text: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 15))
                .foregroundColor(isSelected ? .white : .black)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(isSelected ? truemateBlue : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? truemateBlue : truemateBlue.opacity(0.6), lineWidth: 1)
                )
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

