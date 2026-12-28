import SwiftUI

struct UpcomingRemindersContent: View {
    @EnvironmentObject var remindersData: RemindersData
    
    var body: some View {
        let groups = remindersData.upcomingReminderGroups
        Group {
            if groups.allSatisfy({ $0.reminders.isEmpty }) {
                NoReminderItemsView(emptyList: .noUpcomingReminders)
            }
            ForEach(groups) { group in
                UpcomingReminderGroupView(group: group)
            }
        }
    }
}

private struct UpcomingReminderGroupView: View {
    @ObservedObject private var userPreferences = UserPreferences.shared

    let group: UpcomingReminderGroup

    private static let undatedBatchSize = 10
    @State private var undatedDisplayCount = undatedBatchSize
    @State private var targetedRows: Set<String> = []

    private static let headerRowId = "header"

    private var visibleReminders: [ReminderItem] {
        guard group.kind == .undated else { return group.reminders }
        return Array(group.reminders.prefix(undatedDisplayCount))
    }

    var body: some View {
        groupHeader
            .modifier(dropTarget(rowId: Self.headerRowId))

        ForEach(visibleReminders) { reminderItem in
            ReminderItemView(
                reminderItem: reminderItem,
                showCalendarTitle: userPreferences.showUpcomingReminderListName
            )
            .onDrag { NSItemProvider(reminderId: reminderItem.id) }
            .modifier(dropTarget(rowId: reminderItem.id))
        }

        if visibleReminders.count < group.reminders.count {
            ShowMoreRemindersButton {
                undatedDisplayCount += Self.undatedBatchSize
            }
        }
    }

    private var groupHeader: some View {
        Text(group.title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(headerColor)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 3)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.accentColor.opacity(targetedRows.isEmpty ? 0 : 0.25))
            )
            .contentShape(Rectangle())
    }

    private var headerColor: Color {
        if group.kind == .overdue {
            return .rmbColor(.expiredDate)
        }
        return group.reminders.isEmpty ? .secondary : .primary
    }

    private func dropTarget(rowId: String) -> ReminderDropTargetModifier {
        ReminderDropTargetModifier(
            groupKind: group.kind,
            isTargeted: Binding(
                get: { targetedRows.contains(rowId) },
                set: { isTargeted in
                    if isTargeted {
                        targetedRows.insert(rowId)
                    } else {
                        targetedRows.remove(rowId)
                    }
                }
            )
        )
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
