import SwiftUI

/// The upcoming reminders, with one list section for each day.
struct UpcomingRemindersContent: View {
    @EnvironmentObject var remindersData: RemindersData

    var body: some View {
        let groups = UpcomingReminderGroup.groups(reminders: remindersData.upcomingReminders)
        ForEach(groups) { group in
            UpcomingReminderSection(group: group, isFirst: group.id == groups.first?.id)
        }
    }
}

private struct UpcomingReminderSection: View {
    @ObservedObject private var userPreferences = UserPreferences.shared

    let group: UpcomingReminderGroup
    let isFirst: Bool

    @State private var targetedRows: Set<String> = []

    private var day: Date? {
        guard case .day(let day) = group.kind else { return nil }
        return day
    }

    var body: some View {
        Section(header: header) {
            if group.reminders.isEmpty {
                NothingPlannedRow()
                    .modifier(dropTarget(rowId: "empty"))
            }
            ForEach(group.reminders) { reminderItem in
                ReminderItemView(
                    reminderItem: reminderItem,
                    showCalendarTitle: userPreferences.showUpcomingReminderListName,
                    showsOnlyTime: day != nil
                )
                .modifier(dropTarget(rowId: reminderItem.id))
            }
        }
        .modifier(ListSectionModifier())
    }

    private var header: some View {
        DaySectionHeader(
            title: group.title,
            subtitle: group.subtitle,
            isOverdue: group.kind == .overdue,
            isDropTargeted: !targetedRows.isEmpty,
            accessories: {
                if isFirst, userPreferences.filterUpcomingRemindersByCalendar {
                    CalendarTitleIndicator(
                        symbol: .filterCircle,
                        helpText: rmbLocalized(.upcomingRemindersFilterByCalendarEnabledHelp)
                    )
                }
            }
        )
        .modifier(dropTarget(rowId: "header"))
    }

    private func dropTarget(rowId: String) -> ReminderDropTargetModifier {
        ReminderDropTargetModifier(day: day, rowId: rowId, targetedRows: $targetedRows)
    }
}

#Preview {
    List {
        UpcomingRemindersContent()
    }
    .listStyle(.sidebar)
    .frame(width: 340, height: 460)
    .previewEnvironment()
}
