import SwiftUI

struct StatusBadge: View {
    let status: WarrantyStatus
    var detailText: String? = nil
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.sfSymbol)
                .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))

            Text(detailText ?? status.title)
                .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(status.color.opacity(0.14), in: Capsule())
        .overlay {
            Capsule()
                .stroke(status.color.opacity(0.28), lineWidth: 0.75)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Warranty status: \(detailText ?? status.title)")
    }
}
