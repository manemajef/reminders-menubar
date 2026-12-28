import Foundation

struct AgendaEntry: Identifiable, Equatable {
    enum Content: Equatable {
        case event(AgendaEvent)
        case reminder(ReminderItem)
        /// The reminder being typed, shown where it will end up.
        case draft(title: String)
        case now
    }

    let id: String
    let content: Content
    /// Empty for entries that take the whole day.
    var startDate: Date?
    var endDate: Date?
}

struct AgendaDay: Identifiable, Equatable {
    let day: Date
    let entries: [AgendaEntry]

    var id: Date { day }

    init(
        day: Date,
        events: [AgendaEvent],
        reminders: [ReminderItem],
        draft: AgendaEntry? = nil,
        now: Date? = nil
    ) {
        self.day = day

        let entries = events.compactMap { Self.entry(for: $0, on: day) }
            + reminders.map(Self.entry(for:))
            + [draft].compactMap { $0 }
        let allDayEntries = entries.filter { $0.startDate == nil }
        var timedEntries = entries.filter { $0.startDate != nil }
        if let now, !timedEntries.isEmpty {
            timedEntries.append(AgendaEntry(id: "now", content: .now, startDate: now))
        }

        // The offset keeps the order of entries that start at the same time.
        let sortedEntries = timedEntries.enumerated().sorted {
            ($0.element.startDate ?? day, $0.offset) < ($1.element.startDate ?? day, $1.offset)
        }
        self.entries = allDayEntries + sortedEntries.map(\.element)
    }

    private static func entry(for reminderItem: ReminderItem) -> AgendaEntry {
        let reminder = reminderItem.reminder
        return AgendaEntry(
            id: "reminder-\(reminderItem.id)",
            content: .reminder(reminderItem),
            startDate: reminder.hasTime ? reminder.dueDateComponents?.date : nil
        )
    }

    /// The part of the event that falls on the day, or nil if there is none.
    private static func entry(for event: AgendaEvent, on day: Date) -> AgendaEntry? {
        guard let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: day),
              event.startDate < nextDay,
              event.endDate > day || event.startDate >= day else {
            return nil
        }

        let coversWholeDay = event.startDate <= day && event.endDate >= nextDay
        guard !event.isAllDay, !coversWholeDay else {
            return AgendaEntry(id: "event-\(event.id)", content: .event(event))
        }
        return AgendaEntry(
            id: "event-\(event.id)",
            content: .event(event),
            startDate: max(event.startDate, day),
            endDate: min(event.endDate, nextDay)
        )
    }
}
