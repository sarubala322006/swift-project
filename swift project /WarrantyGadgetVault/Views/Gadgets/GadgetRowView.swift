import SwiftUI

struct GadgetRowView: View {
    let gadget: Gadget
    var receiptThumbnail: UIImage? = nil

    private var status: WarrantyStatus {
        gadget.warrantyStatus()
    }

    var body: some View {
        HStack(spacing: 14) {
            iconOrThumbnail

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(gadget.productName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        Text("\(gadget.brand) • \(gadget.category.displayName)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    StatusBadge(status: status, compact: true)
                }

                HStack(spacing: 12) {
                    Label(
                        "Bought \(FormatHelper.formatShortDate(gadget.purchaseDate))",
                        systemImage: "cart"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Label(
                        "Exp \(FormatHelper.formatShortDate(gadget.warrantyExpiryDate))",
                        systemImage: "calendar.badge.clock"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous)
                .stroke(AppConstants.Colors.subtleBorder, lineWidth: 0.75)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(gadget.productName) by \(gadget.brand), \(gadget.category.displayName), purchased \(FormatHelper.formatDate(gadget.purchaseDate)), warranty expires \(FormatHelper.formatDate(gadget.warrantyExpiryDate)), status \(status.title)")
    }

    @ViewBuilder
    private var iconOrThumbnail: some View {
        if let receiptThumbnail {
            Image(uiImage: receiptThumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(gadget.category.accentColor.opacity(0.14))
                    .frame(width: 56, height: 56)

                Image(systemName: gadget.category.sfSymbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(gadget.category.accentColor)
            }
        }
    }
}
