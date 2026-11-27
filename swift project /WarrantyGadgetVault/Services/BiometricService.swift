import Foundation
import LocalAuthentication

enum BiometricType: Sendable, Equatable {
    case faceID
    case touchID
    case opticID
    case none

    var displayName: String {
        switch self {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        case .none:
            return "Biometrics"
        }
    }

    var sfSymbol: String {
        switch self {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        case .opticID:
            return "opticid"
        case .none:
            return "lock.shield"
        }
    }
}

enum BiometricAuthError: LocalizedError, Equatable {
    case unavailable(String)
    case cancelled
    case fallbackRequested
    case failed(String)
    case lockedOut

    var errorDescription: String? {
        switch self {
        case .unavailable(let message):
            return message
        case .cancelled:
            return "Biometric authentication was cancelled."
        case .fallbackRequested:
            return "Please sign in with your vault password."
        case .failed(let message):
            return message
        case .lockedOut:
            return "Biometrics is locked due to too many failed attempts. Please unlock your device passcode or use password login."
        }
    }
}

protocol BiometricAuthenticating: Sendable {
    func availableBiometricType() -> BiometricType
    func isBiometricAvailable() -> Bool
    func authenticate(reason: String) async throws -> Bool
}

final class BiometricService: BiometricAuthenticating, @unchecked Sendable {
    func availableBiometricType() -> BiometricType {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }

        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .opticID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    func isBiometricAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func availabilityErrorMessage() -> String? {
        let context = LAContext()
        var error: NSError?
        let available = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        if available { return nil }
        return mapLAError(error).localizedDescription
    }

    func authenticate(reason: String) async throws -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        context.localizedFallbackTitle = "Use Password"

        var authError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            throw mapLAError(authError)
        }

        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
        } catch let error as NSError {
            throw mapLAError(error)
        }
    }

    private func mapLAError(_ error: NSError?) -> BiometricAuthError {
        guard let error else {
            return .unavailable("Biometric authentication is not available on this device.")
        }

        guard let code = LAError.Code(rawValue: error.code) else {
            return .failed(error.localizedDescription)
        }

        switch code {
        case .userCancel, .appCancel, .systemCancel:
            return .cancelled
        case .userFallback:
            return .fallbackRequested
        case .biometryLockout:
            return .lockedOut
        case .biometryNotAvailable:
            return .unavailable("Biometric hardware is unavailable on this device.")
        case .biometryNotEnrolled:
            return .unavailable("No Face ID or Touch ID profile is enrolled in device Settings.")
        case .passcodeNotSet:
            return .unavailable("A device passcode must be set to use biometric authentication.")
        case .authenticationFailed:
            return .failed("Authentication failed. Please try again.")
        default:
            return .failed(error.localizedDescription)
        }
    }
}
