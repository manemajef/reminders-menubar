import Foundation

struct UpcomingReminderGroup: Identifiable, Equatable {
    enum Kind: Hashable {
        case overdue
        case day(Date)
        case undated
    }

    let kind: Kind
    let reminders: [ReminderItem]

    var id: Kind { kind }

    var title: String {
        switch kind {
        case .overdue:
            return rmbLocalized(.upcomingRemindersOverdueGroupTitle)
        case .day(let day):
            return day.agendaDayDescription
        case .undated:
            return rmbLocalized(.upcomingRemindersNoDateGroupTitle)
        }
    }

    /// Groups reminders by due day. Expects `datedReminders` to be sorted by due date.
    /// Today and tomorrow are included even when empty (if the interval covers them),
    /// so reminders can be dropped there.
    static func groups(
        datedReminders: [ReminderItem],
        undatedReminders: [ReminderItem],
        interval: ReminderInterval,
        now: Date = Date()
    ) -> [UpcomingReminderGroup] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)

        var overdueReminders: [ReminderItem] = []
        var remindersByDay: [Date: [ReminderItem]] = [:]
        for day in alwaysVisibleDays(for: interval, today: today) {
            remindersByDay[day] = []
        }

        for reminderItem in datedReminders {
            guard let dueDate = reminderItem.reminder.dueDateComponents?.date else { continue }
            let dueDay = calendar.startOfDay(for: dueDate)
            if dueDay < today {
                overdueReminders.append(reminderItem)
            } else {
                remindersByDay[dueDay, default: []].append(reminderItem)
            }
        }

        var groups: [UpcomingReminderGroup] = []
        if !overdueReminders.isEmpty {
            groups.append(UpcomingReminderGroup(kind: .overdue, reminders: overdueReminders))
        }
        for (day, reminders) in remindersByDay.sorted(by: { $0.key < $1.key }) {
            groups.append(UpcomingReminderGroup(kind: .day(day), reminders: reminders))
        }
        if !undatedReminders.isEmpty {
            groups.append(UpcomingReminderGroup(kind: .undated, reminders: undatedReminders))
        }
        return groups
    }

    private static func alwaysVisibleDays(for interval: ReminderInterval, today: Date) -> [Date] {
        switch interval {
        case .due:
            return []
        case .today:
            return [today]
        case .week, .month, .all:
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)
            return [today, tomorrow].compactMap { $0 }
        }
    }
}
