import SwiftUI

struct AuthLandingView: View {

    @Environment(AppDataStore.self) private var store
    @State private var showSignUp = false
    var onAuthenticated: () -> Void
    var onGuest: () -> Void

    var body: some View {
        NavigationStack {
            SignInView(
                onSignIn: { email, password in
                    Task {
                        let success = await store.authenticate(
                            action: .signIn,
                            email: email,
                            password: password
                        )
                        if success {
                            await MainActor.run {
                                showSignUp = false
                                onAuthenticated()
                            }
                        }
                    }
                },
                onGuest: {
                    store.isGuestUser = true
                    onGuest()
                },
                onShowSignUp: {
                    showSignUp = true
                }
            )
            .navigationDestination(isPresented: $showSignUp) {
                SignUpView(
                    onSignUp: { name, emailOrPhone, password in
                        Task {
                            let success = await store.authenticate(
                                action: .signUp,
                                name: name,
                                email: emailOrPhone,
                                password: password
                            )
                            if success {
                                await MainActor.run {
                                    showSignUp = false
                                    onAuthenticated()
                                }
                            }
                        }
                    },
                    onShowSignIn: {
                        showSignUp = false
                    }
                )
            }
        }
    }
}

struct SignInView: View {

    @State private var email = ""
    @State private var password = ""
    @State private var hidePassword = true

    @Environment(AppDataStore.self) private var store
    var onSignIn: (String, String) -> Void
    var onGuest: () -> Void
    var onShowSignUp: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer(minLength: 70)

                Text("Sign In")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(Color(red: 0.18, green: 0.31, blue: 0.96))

                AuthTextField(title: "Email", text: $email, keyboard: .emailAddress)
                AuthSecureField(title: "Password", text: $password, hidePassword: $hidePassword)

                HStack {
                    Spacer()
                    Button("Forgot Password?") { }
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                Button("Sign in using OTP") { }
                    .font(.system(size: 14))
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.secondary)

                AuthDivider()

                AuthSocialButton(title: "Continue with Google", systemImage: "globe") { }
                AuthSocialButton(title: "Continue with Apple", systemImage: "apple.logo") { }

                if let authErrorMessage = store.authErrorMessage {
                    Text(authErrorMessage)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                }

                Button(action: { onSignIn(email, password) }) {
                    Text("Sign In")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundColor(.white)
                        .background(Color(red: 0.18, green: 0.31, blue: 0.96))
                        .cornerRadius(14)
                }
                .disabled(store.isAuthenticating)

                HStack(spacing: 4) {
                    Text("New to our app?")
                        .foregroundColor(.secondary)
                    Button("Sign Up", action: onShowSignUp)
                        .foregroundColor(Color(red: 0.18, green: 0.31, blue: 0.96))
                }
                .font(.system(size: 15))
                .frame(maxWidth: .infinity)

                Button(action: onGuest) {
                    Text("Continue as Guest")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundColor(.primary)
                        .background(Color(.systemBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                        .cornerRadius(14)
                }
                .padding(.top, 8)

                Spacer(minLength: 40)
            }
            .padding(.horizontal, 28)
        }
        .background(Color(.systemBackground))
        .navigationBarBackButtonHidden(true)
    }
}

struct SignUpView: View {

    @State private var name = ""
    @State private var emailOrPhone = ""
    @State private var password = ""
    @State private var hidePassword = true
    @State private var acceptedTerms = false

    @Environment(AppDataStore.self) private var store
    var onSignUp: (String, String, String) -> Void
    var onShowSignIn: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Spacer(minLength: 70)

                Text("Sign Up")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(Color(red: 0.18, green: 0.31, blue: 0.96))

                AuthTextField(title: "Name", text: $name)
                AuthTextField(title: "Email/Phone Number", text: $emailOrPhone)
                AuthSecureField(title: "Password", text: $password, hidePassword: $hidePassword)

                AuthDivider()

                AuthSocialButton(title: "Continue with Google", systemImage: "globe") { }
                AuthSocialButton(title: "Continue with Apple", systemImage: "apple.logo") { }

                Toggle(isOn: $acceptedTerms) {
                    Text("I agree to the Terms of Service and Privacy Policy")
                        .font(.system(size: 13))
                }
                .toggleStyle(.checkbox)

                if let authErrorMessage = store.authErrorMessage {
                    Text(authErrorMessage)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                }

                Button(action: { onSignUp(name, emailOrPhone, password) }) {
                    Text("Sign Up")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundColor(.white)
                        .background(Color(red: 0.18, green: 0.31, blue: 0.96))
                        .cornerRadius(14)
                }
                .disabled(store.isAuthenticating)

                HStack(spacing: 4) {
                    Text("Already an user?")
                        .foregroundColor(.secondary)
                    Button("Sign In", action: onShowSignIn)
                        .foregroundColor(Color(red: 0.18, green: 0.31, blue: 0.96))
                }
                .font(.system(size: 15))
                .frame(maxWidth: .infinity)

                Spacer(minLength: 40)
            }
            .padding(.horizontal, 28)
        }
        .background(Color(.systemBackground))
    }
}

struct AuthTextField: View {
    var title: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        TextField(title, text: $text)
            .keyboardType(keyboard)
            .textInputAutocapitalization(.never)
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(red: 0.62, green: 0.67, blue: 0.86), lineWidth: 1)
            )
    }
}

struct AuthSecureField: View {
    var title: String
    @Binding var text: String
    @Binding var hidePassword: Bool

    var body: some View {
        HStack {
            Group {
                if hidePassword {
                    SecureField(title, text: $text)
                } else {
                    TextField(title, text: $text)
                }
            }
            .textInputAutocapitalization(.never)

            Button {
                hidePassword.toggle()
            } label: {
                Image(systemName: hidePassword ? "eye.slash" : "eye")
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(red: 0.62, green: 0.67, blue: 0.86), lineWidth: 1)
        )
    }
}

struct AuthSocialButton: View {
    var title: String
    var systemImage: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                Text(title)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundColor(.primary)
            .background(Color(.systemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(.systemGray4), lineWidth: 1)
            )
            .cornerRadius(14)
        }
    }
}

struct AuthDivider: View {
    var body: some View {
        HStack {
            Rectangle().fill(Color(.systemGray4)).frame(height: 1)
            Text("Or")
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
            Rectangle().fill(Color(.systemGray4)).frame(height: 1)
        }
        .padding(.vertical, 8)
    }
}

struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .foregroundColor(configuration.isOn ? Color(red: 0.18, green: 0.31, blue: 0.96) : .secondary)
                configuration.label
            }
        }
        .buttonStyle(.plain)
    }
}

extension ToggleStyle where Self == CheckboxToggleStyle {
    static var checkbox: CheckboxToggleStyle { CheckboxToggleStyle() }
}
