import SwiftUI

/// One day of the agenda, or the overdue reminders if there is no day.
struct AgendaDaySection: View {
    let day: Date?
    let entries: [AgendaEntry]

    @State private var targetedRows: Set<String> = []

    var body: some View {
        Section(header: header) {
            if entries.isEmpty {
                NothingPlannedRow()
                    .padding(.leading, AgendaRowLayout.titleIndent)
                    .modifier(dropTarget(rowId: "empty"))
            }
            ForEach(entries) { entry in
                AgendaEntryRow(entry: entry, showsDueDate: day == nil)
                    .modifier(dropTarget(rowId: entry.id))
            }
        }
        .modifier(ListSectionModifier())
    }

    private var header: some View {
        DaySectionHeader(
            title: day?.agendaDayTitle ?? rmbLocalized(.upcomingRemindersOverdueGroupTitle),
            subtitle: day?.agendaDaySubtitle,
            isOverdue: day == nil,
            isDropTargeted: !targetedRows.isEmpty,
            accessories: { EmptyView() }
        )
        // Keeps the heading closer to its own rows than to the day before.
        .padding(.top, 10)
        .padding(.bottom, -6)
        .modifier(dropTarget(rowId: "header"))
    }

    private func dropTarget(rowId: String) -> ReminderDropTargetModifier {
        ReminderDropTargetModifier(day: day, rowId: rowId, targetedRows: $targetedRows)
    }
}
