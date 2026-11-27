import SwiftUI

struct BiometricLoginView: View {
    let userName: String
    let biometricType: BiometricType
    let isAuthenticating: Bool
    let errorMessage: String?
    let onUnlockTap: () -> Void
    let onFallbackTap: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(AppConstants.Colors.vaultIndigo.opacity(0.14))
                        .frame(width: 104, height: 104)

                    Image(systemName: biometricType.sfSymbol)
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(AppConstants.Colors.vaultIndigo)
                }
                .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text("Welcome Back, \(userName)")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)

                    Text("Unlock your Warranty & Receipt Vault with \(biometricType.displayName).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }

            if let errorMessage, !errorMessage.isEmpty {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(spacing: 12) {
                PrimaryButton(
                    title: "Unlock with \(biometricType.displayName)",
                    systemImage: biometricType.sfSymbol,
                    isLoading: isAuthenticating,
                    action: onUnlockTap
                )

                PrimaryButton(
                    title: "Use Vault Password Instead",
                    systemImage: "key.fill",
                    variant: .secondary,
                    action: onFallbackTap
                )
            }

            Spacer()

            Text("Local device authentication protects access to receipts and serial numbers stored on this iPhone.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}
