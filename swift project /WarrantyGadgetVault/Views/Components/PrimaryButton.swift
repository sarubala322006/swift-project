import SwiftUI

enum PrimaryButtonStyleVariant {
    case primary
    case secondary
    case destructive
}

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var variant: PrimaryButtonStyleVariant = .primary
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(foregroundColor)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.body.weight(.semibold))
                }

                Text(title)
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .foregroundStyle(foregroundColor)
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: AppConstants.Layout.buttonCornerRadius, style: .continuous))
            .overlay {
                if variant == .secondary {
                    RoundedRectangle(cornerRadius: AppConstants.Layout.buttonCornerRadius, style: .continuous)
                        .stroke(AppConstants.Colors.subtleBorder, lineWidth: 1)
                }
            }
        }
        .disabled(isDisabled || isLoading)
        .opacity(isDisabled ? 0.55 : 1)
        .accessibilityLabel(title)
    }

    private var foregroundColor: Color {
        switch variant {
        case .primary, .destructive:
            return .white
        case .secondary:
            return .primary
        }
    }

    private var backgroundColor: Color {
        switch variant {
        case .primary:
            return AppConstants.Colors.vaultIndigo
        case .secondary:
            return AppConstants.Colors.cardBackground
        case .destructive:
            return .red
        }
    }
}
