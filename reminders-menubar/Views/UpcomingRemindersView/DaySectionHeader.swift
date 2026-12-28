import SwiftUI

struct DaySectionHeader<Accessories: View>: View {
    let title: String
    let subtitle: String?
    var isOverdue = false
    var isDropTargeted = false
    @ViewBuilder var accessories: () -> Accessories

    var body: some View {
        CalendarTitle(
            title: title,
            color: isOverdue ? .rmbColor(.expiredDate) : .primary,
            accessories: {
                if let subtitle {
                    Text(subtitle)
                        .foregroundColor(.secondary)
                }
                accessories()
            }
        )
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.accentColor.opacity(isDropTargeted ? 0.25 : 0))
                .padding(.horizontal, -4)
        )
        .contentShape(Rectangle())
    }
}

struct NothingPlannedRow: View {
    var body: some View {
        Text(rmbLocalized(.agendaNothingPlanned))
            .font(.callout)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
    }
}
