import CryptoKit
import Foundation
import Observation
import Security

enum AuthError: LocalizedError, Equatable {
    case invalidInput(String)
    case invalidCredentials
    case keychainFailure

    var errorDescription: String? {
        switch self {
        case .invalidInput(let message):
            return message
        case .invalidCredentials:
            return "Email or local vault password does not match the saved profile."
        case .keychainFailure:
            return "Unable to access secure local credential storage."
        }
    }
}

@MainActor
@Observable
final class AuthenticationService {
    private(set) var currentUser: User?
    private(set) var isAuthenticated: Bool = false

    private let userDefaults: UserDefaults
    private let keychainAccount = "com.warrantyvault.local.passcode"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.currentUser = loadSavedUser()
    }

    var hasRegisteredLocalAccount: Bool {
        currentUser != nil && readCredentialRecord() != nil
    }

    /// Authenticates against an existing local vault profile or initializes a new local profile
    /// when none has been configured on this device yet.
    /// Note: This is local on-device vault protection, not server-grade remote authentication.
    func signIn(
        email: String,
        password: String,
        fullName: String? = nil
    ) throws {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let emailError = ValidationHelper.validateEmail(trimmedEmail) {
            throw AuthError.invalidInput(emailError)
        }
        if let passwordError = ValidationHelper.validatePassword(password) {
            throw AuthError.invalidInput(passwordError)
        }

        if let existingUser = currentUser, let storedCredential = readCredentialRecord() {
            let candidateHash = hashPassword(password, salt: storedCredential.salt)
            guard existingUser.email.lowercased() == trimmedEmail,
                  candidateHash == storedCredential.hash else {
                throw AuthError.invalidCredentials
            }

            var updatedUser = existingUser
            updatedUser.lastAuthenticatedAt = .now
            saveUser(updatedUser)
            currentUser = updatedUser
            isAuthenticated = true
        } else {
            let salt = UUID().uuidString
            let hash = hashPassword(password, salt: salt)
            let credential = LocalCredentialRecord(salt: salt, hash: hash)
            guard saveCredentialRecord(credential) else {
                throw AuthError.keychainFailure
            }

            let resolvedName = (fullName?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap {
                $0.isEmpty ? nil : $0
            } ?? deriveDisplayName(from: trimmedEmail)

            let notifications = userDefaults.bool(forKey: AppConstants.UserDefaultsKeys.notificationsEnabled)

            let newUser = User(
                fullName: resolvedName,
                email: trimmedEmail,
                notificationsEnabled: notifications,
                lastAuthenticatedAt: .now
            )
            saveUser(newUser)
            currentUser = newUser
            isAuthenticated = true
        }
    }

    func logout() {
        isAuthenticated = false
    }

    func setNotificationsPreference(_ enabled: Bool) {
        userDefaults.set(enabled, forKey: AppConstants.UserDefaultsKeys.notificationsEnabled)
        if var user = currentUser {
            user.notificationsEnabled = enabled
            saveUser(user)
            currentUser = user
        }
    }

    func updateUserProfile(fullName: String) {
        let trimmed = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var user = currentUser else { return }
        user.fullName = trimmed
        saveUser(user)
        currentUser = user
    }

    func resetLocalAccount() {
        deleteCredentialRecord()
        userDefaults.removeObject(forKey: AppConstants.UserDefaultsKeys.savedUser)
        currentUser = nil
        isAuthenticated = false
    }

    private func deriveDisplayName(from email: String) -> String {
        let prefix = email.split(separator: "@").first.map(String.init) ?? "Vault Owner"
        return prefix
            .replacingOccurrences(of: ".", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    private func loadSavedUser() -> User? {
        guard let data = userDefaults.data(forKey: AppConstants.UserDefaultsKeys.savedUser) else {
            return nil
        }
        return try? JSONDecoder().decode(User.self, from: data)
    }

    private func saveUser(_ user: User) {
        if let data = try? JSONEncoder().encode(user) {
            userDefaults.set(data, forKey: AppConstants.UserDefaultsKeys.savedUser)
        }
    }

    private func hashPassword(_ password: String, salt: String) -> String {
        let input = Data((salt + ":" + password).utf8)
        let digest = SHA256.hash(data: input)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private struct LocalCredentialRecord: Codable {
        let salt: String
        let hash: String
    }

    private func saveCredentialRecord(_ record: LocalCredentialRecord) -> Bool {
        guard let data = try? JSONEncoder().encode(record) else { return false }
        deleteCredentialRecord()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrService as String: AppConstants.appName,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    private func readCredentialRecord() -> LocalCredentialRecord? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrService as String: AppConstants.appName,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(LocalCredentialRecord.self, from: data)
    }

    private func deleteCredentialRecord() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrService as String: AppConstants.appName
        ]
        SecItemDelete(query as CFDictionary)
    }
}
