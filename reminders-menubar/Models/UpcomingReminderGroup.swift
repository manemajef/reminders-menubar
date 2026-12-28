import Foundation

struct UpcomingReminderGroup: Identifiable, Equatable {
    enum Kind: Hashable {
        case overdue
        case day(Date)
    }

    let kind: Kind
    let reminders: [ReminderItem]

    var id: Kind { kind }

    var title: String {
        switch kind {
        case .overdue:
            return rmbLocalized(.upcomingRemindersOverdueGroupTitle)
        case .day(let day):
            return day.agendaDayTitle
        }
    }

    var subtitle: String? {
        switch kind {
        case .overdue:
            return nil
        case .day(let day):
            return day.agendaDaySubtitle
        }
    }

    /// Groups reminders by due day. Expects `reminders` to be sorted by due date.
    /// Today and tomorrow are included even when empty, so reminders can be dropped there.
    static func groups(reminders: [ReminderItem], now: Date = Date()) -> [UpcomingReminderGroup] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)

        var overdueReminders: [ReminderItem] = []
        var remindersByDay: [Date: [ReminderItem]] = [today: []]
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) {
            remindersByDay[tomorrow] = []
        }

        for reminderItem in reminders {
            guard let dueDate = reminderItem.reminder.dueDateComponents?.date else { continue }
            let dueDay = calendar.startOfDay(for: dueDate)
            if dueDay < today {
                overdueReminders.append(reminderItem)
            } else {
                remindersByDay[dueDay, default: []].append(reminderItem)
            }
        }

        let dayGroups = remindersByDay
            .sorted { $0.key < $1.key }
            .map { UpcomingReminderGroup(kind: .day($0.key), reminders: $0.value) }
        if overdueReminders.isEmpty {
            return dayGroups
        }
        return [UpcomingReminderGroup(kind: .overdue, reminders: overdueReminders)] + dayGroups
    }
}
