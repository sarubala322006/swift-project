import SwiftUI

struct LoginView: View {
    @State var viewModel: LoginViewModel
    @State private var showResetConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // MARK: Header
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [AppConstants.Colors.vaultIndigo, AppConstants.Colors.vaultTeal],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 76, height: 76)

                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .accessibilityHidden(true)

                        Text(viewModel.hasRegisteredLocalAccount ? "Sign In to Vault" : "Create Local Vault Profile")
                            .font(.title2.bold())

                        Text(
                            viewModel.hasRegisteredLocalAccount
                            ? "Enter your local vault credentials to unlock your gadget warranties and receipts."
                            : "Set up a local on-device profile to protect your gadget warranties, serial numbers, and receipts."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    // MARK: Fields
                    VStack(spacing: 16) {
                        if !viewModel.hasRegisteredLocalAccount {
                            CustomTextField(
                                title: "Full Name (Optional)",
                                placeholder: "Alex Morgan",
                                text: $viewModel.fullName,
                                systemImage: "person.fill",
                                textInputAutocapitalization: .words
                            )
                        }

                        CustomTextField(
                            title: "Email Address",
                            placeholder: "you@example.com",
                            text: $viewModel.email,
                            systemImage: "envelope.fill",
                            keyboardType: .emailAddress,
                            textInputAutocapitalization: .never,
                            errorMessage: viewModel.emailError
                        )

                        CustomTextField(
                            title: "Local Vault Password",
                            placeholder: "Minimum 6 characters",
                            text: $viewModel.password,
                            systemImage: "lock.fill",
                            isSecure: true,
                            textInputAutocapitalization: .never,
                            errorMessage: viewModel.passwordError
                        )
                    }

                    // MARK: Error
                    if let generalError = viewModel.generalError, !generalError.isEmpty {
                        Label(generalError, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // MARK: Actions
                    VStack(spacing: 12) {
                        PrimaryButton(
                            title: viewModel.hasRegisteredLocalAccount ? "Unlock Vault" : "Create Local Vault",
                            systemImage: "lock.open.fill",
                            isLoading: viewModel.isAuthenticating
                        ) {
                            viewModel.signInWithCredentials()
                        }

                        if viewModel.hasRegisteredLocalAccount {
                            Button("Switch or Reset Local Profile") {
                                showResetConfirmation = true
                            }
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                        }
                    }

                    Text("Note: Credentials protect local on-device access only and do not connect to an external authentication server.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                }
                .padding(24)
            }
            .background(AppConstants.Colors.groupedBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .alert("Reset Local Vault Profile?", isPresented: $showResetConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Reset Profile", role: .destructive) {
                    viewModel.resetLocalProfile()
                }
            } message: {
                Text("This clears your local login email and vault password on this device. Your saved gadgets and receipts remain stored.")
            }
        }
    }
}
