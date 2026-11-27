import Foundation
import Observation

@MainActor
@Observable
final class LoginViewModel {
    var fullName: String = ""
    var email: String = ""
    var password: String = ""
    var emailError: String?
    var passwordError: String?
    var generalError: String?
    var isAuthenticating: Bool = false

    private let authService: AuthenticationService

    init(authService: AuthenticationService) {
        self.authService = authService
        if let savedEmail = authService.currentUser?.email {
            self.email = savedEmail
        }
    }

    var hasRegisteredLocalAccount: Bool {
        authService.hasRegisteredLocalAccount
    }

    func signInWithCredentials() {
        emailError = ValidationHelper.validateEmail(email)
        passwordError = ValidationHelper.validatePassword(password)
        generalError = nil

        guard emailError == nil, passwordError == nil else {
            return
        }

        isAuthenticating = true
        defer { isAuthenticating = false }

        do {
            try authService.signIn(
                email: email,
                password: password,
                fullName: hasRegisteredLocalAccount ? nil : fullName
            )
            password = ""
        } catch {
            generalError = error.localizedDescription
        }
    }

    func resetLocalProfile() {
        authService.resetLocalAccount()
        fullName = ""
        email = ""
        password = ""
        emailError = nil
        passwordError = nil
        generalError = nil
    }
}
