import SwiftUI

struct RecentGadgetCard: View {
    let gadget: Gadget
    var receiptThumbnail: UIImage? = nil

    private var status: WarrantyStatus {
        gadget.warrantyStatus()
    }

    private var daysRemaining: Int {
        gadget.daysRemaining()
    }

    var body: some View {
        HStack(spacing: 14) {
            thumbnailView

            VStack(alignment: .leading, spacing: 4) {
                Text(gadget.productName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text("\(gadget.brand) • \(gadget.category.displayName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Label("Exp. \(FormatHelper.formatShortDate(gadget.warrantyExpiryDate))", systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    StatusBadge(
                        status: status,
                        detailText: FormatHelper.formatRemainingDays(daysRemaining),
                        compact: true
                    )
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(AppConstants.Colors.cardBackground, in: RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppConstants.Layout.cardCornerRadius, style: .continuous)
                .stroke(AppConstants.Colors.subtleBorder, lineWidth: 0.75)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(gadget.productName) by \(gadget.brand), \(status.title), expires \(FormatHelper.formatDate(gadget.warrantyExpiryDate))")
    }

    @ViewBuilder
    private var thumbnailView: some View {
        if let receiptThumbnail {
            Image(uiImage: receiptThumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(gadget.category.accentColor.opacity(0.14))
                    .frame(width: 52, height: 52)

                Image(systemName: gadget.category.sfSymbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(gadget.category.accentColor)
            }
        }
    }
}
