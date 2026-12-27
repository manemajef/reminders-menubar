#if DEBUG
import AppKit
import EventKit

/// An event store that lives in memory. Nothing it holds reaches Apple Reminders.
final class MockEventStore: EKEventStore {
    private var lists: [EKCalendar] = []
    private var reminders: [EKReminder] = []

    convenience init(_ snapshot: MockReminders.Snapshot) {
        self.init()
        fill(with: snapshot)
    }

    private func fill(with snapshot: MockReminders.Snapshot) {
        // Moves the dates forward, so an older copy looks the same as on the day it was made.
        let calendar = Calendar.current
        let age = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: snapshot.createdAt),
            to: calendar.startOfDay(for: Date())
        ).day ?? 0

        for mockList in snapshot.lists {
            let list = EKCalendar(for: .reminder, eventStore: self)
            list.title = mockList.title
            if mockList.rgb.count == 3 {
                list.color = NSColor(srgbRed: mockList.rgb[0], green: mockList.rgb[1], blue: mockList.rgb[2], alpha: 1)
            }
            lists.append(list)

            for mockReminder in mockList.reminders {
                let parent = add(mockReminder, to: list, parentId: nil, age: age)
                for mockChild in mockReminder.children {
                    add(mockChild, to: list, parentId: parent.calendarItemIdentifier, age: age)
                }
            }
        }
    }

    @discardableResult
    private func add(
        _ mock: MockReminders.Reminder,
        to list: EKCalendar,
        parentId: String?,
        age: Int
    ) -> EKReminder {
        func shifted(_ date: Date) -> Date {
            Calendar.current.date(byAdding: .day, value: age, to: date) ?? date
        }

        let reminder = EKReminder(eventStore: self)
        reminder.calendar = list
        reminder.title = mock.title
        reminder.notes = mock.notes
        reminder.priority = mock.priority
        if let dueDate = mock.dueDate {
            reminder.addDueDateAndAlarm(for: shifted(dueDate), withTime: mock.hasTime)
        }
        if let frequency = mock.frequency.flatMap(EKRecurrenceFrequency.init) {
            reminder.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: frequency, interval: 1, end: nil))
        }
        if let completionDate = mock.completionDate {
            reminder.completionDate = shifted(completionDate)
        }
        reminder.markAsModified(on: shifted(mock.lastModifiedDate))

        let details = MockReminderDetails()
        details.parentId = parentId.flatMap(UUID.init)
        details.tags = mock.tags.map { Tag($0) }
        details.flagged = mock.isFlagged
        details.isUrgentStateEnabledForCurrentUser = mock.isUrgent
        details.url = mock.url
        reminder.mockDetails = details

        reminders.append(reminder)
        return reminder
    }

    // MARK: - Reading

    override func calendars(for entityType: EKEntityType) -> [EKCalendar] {
        entityType == .reminder ? lists : []
    }

    override func calendar(withIdentifier identifier: String) -> EKCalendar? {
        lists.first { $0.calendarIdentifier == identifier }
    }

    override func defaultCalendarForNewReminders() -> EKCalendar? {
        lists.first
    }

    override func predicateForReminders(in calendars: [EKCalendar]?) -> NSPredicate {
        makePredicate(calendars: calendars) { _ in true }
    }

    override func predicateForIncompleteReminders(
        withDueDateStarting startDate: Date?,
        ending endDate: Date?,
        calendars: [EKCalendar]?
    ) -> NSPredicate {
        makePredicate(calendars: calendars) { reminder in
            guard !reminder.isCompleted else { return false }
            guard startDate != nil || endDate != nil else { return true }
            guard let dueDate = reminder.dueDateComponents?.date else { return false }
            return dueDate >= startDate ?? .distantPast && dueDate <= endDate ?? .distantFuture
        }
    }

    private func makePredicate(
        calendars: [EKCalendar]?,
        matches: @escaping (EKReminder) -> Bool
    ) -> NSPredicate {
        let ids = calendars.map { Set($0.map(\.calendarIdentifier)) }
        return NSPredicate { object, _ in
            guard let reminder = object as? EKReminder else { return false }
            if let ids, !ids.contains(reminder.calendar.calendarIdentifier) {
                return false
            }
            return matches(reminder)
        }
    }

    override func fetchReminders(
        matching predicate: NSPredicate,
        completion: @escaping ([EKReminder]?) -> Void
    ) -> Any {
        completion(reminders.filter { predicate.evaluate(with: $0) })
        return NSNull()
    }

    // MARK: - Writing

    override func save(_ reminder: EKReminder, commit: Bool) throws {
        if reminder.mockDetails == nil {
            reminder.mockDetails = MockReminderDetails()
        }
        if !reminders.contains(where: { $0 === reminder }) {
            reminders.append(reminder)
        }
        reminder.markAsModified(on: Date())
        NotificationCenter.default.post(name: .EKEventStoreChanged, object: self)
    }

    override func remove(_ reminder: EKReminder, commit: Bool) throws {
        let id = reminder.calendarItemIdentifier
        reminders.removeAll { $0 === reminder || $0.parentId == id }
        NotificationCenter.default.post(name: .EKEventStoreChanged, object: self)
    }
}

// MARK: - Details without a public API

/// Stands in for the private object from which `EKReminder+Extensions` reads tags, flags, links and parents.
/// The property names have to match the private selectors used there.
final class MockReminderDetails: NSObject {
    var parentId: UUID?
    var tags: [Tag] = []
    var url: URL?

    @objc var flagged = false
    @objc var isUrgentStateEnabledForCurrentUser = false

    @objc var parentReminderID: NSObject? { parentId.map { MockObjectId(uuid: $0) } }
    @objc var hashtags: NSSet { NSSet(array: tags.map { MockHashtag(name: $0.name) }) }
    @objc var attachments: NSArray { NSArray(array: url.map { [MockUrlAttachment(url: $0)] } ?? []) }
}

private final class MockObjectId: NSObject {
    @objc let uuid: NSUUID

    init(uuid: UUID) {
        self.uuid = uuid as NSUUID
    }
}

private final class MockHashtag: NSObject {
    @objc let name: String

    init(name: String) {
        self.name = name
    }
}

private final class MockUrlAttachment: NSObject {
    @objc let url: URL

    init(url: URL) {
        self.url = url
    }

    override static func description() -> String {
        "REMURLAttachment"
    }
}

private var mockDetailsKey: UInt8 = 0

extension EKReminder {
    var mockDetails: MockReminderDetails? {
        get { objc_getAssociatedObject(self, &mockDetailsKey) as? MockReminderDetails }
        set { objc_setAssociatedObject(self, &mockDetailsKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }

    func updateMockDetails(tags: [Tag], isFlagged: Bool, isUrgent: Bool) {
        let details = mockDetails ?? MockReminderDetails()
        details.tags = tags
        details.flagged = isFlagged
        details.isUrgentStateEnabledForCurrentUser = isUrgent
        mockDetails = details
    }

    fileprivate func markAsModified(on date: Date) {
        // The public property is read-only.
        if responds(to: NSSelectorFromString("setLastModifiedDate:")) {
            setValue(date, forKey: "lastModifiedDate")
        }
    }
}
#endif
