#if DEBUG
import Foundation

extension MockReminders {
    /// Made-up reminders. This file is public: don't paste real ones here.
    static var sample: Snapshot {
        Snapshot(createdAt: Date(), lists: [
            List(title: "Personal", rgb: [0.0, 0.48, 1.0], reminders: [
                Reminder(title: "Water the plants", dueDate: day(0), frequency: 1, tags: ["home"]),
                Reminder(
                    title: "Call the dentist",
                    notes: "Ask about moving the appointment to a morning slot.",
                    dueDate: day(-1, hour: 10),
                    hasTime: true,
                    priority: 1,
                    lastModifiedDate: day(-2)
                ),
                Reminder(
                    title: "Plan the weekend trip",
                    dueDate: day(3),
                    tags: ["travel"],
                    isFlagged: true,
                    children: [
                        Reminder(title: "Book the train", url: URL(string: "https://example.com/trains")),
                        Reminder(title: "Check the weather"),
                        Reminder(title: "Pick a place to stay", completionDate: day(-1))
                    ]
                ),
                Reminder(title: "Renew the library card", completionDate: day(-3), lastModifiedDate: day(-3))
            ]),
            List(title: "Work", rgb: [1.0, 0.58, 0.0], reminders: [
                Reminder(
                    title: "Send the project update",
                    notes: "Include the timeline and open questions.",
                    dueDate: day(0, hour: 23),
                    hasTime: true,
                    priority: 5,
                    tags: ["review", "important"],
                    isUrgent: true
                ),
                Reminder(
                    title: "Review the pull request",
                    url: URL(string: "https://github.com/DamascenoRafael/reminders-menubar"),
                    tags: ["review"],
                    lastModifiedDate: day(-1)
                ),
                Reminder(title: "Prepare slides for Monday, including the part about next quarter", dueDate: day(6))
            ]),
            List(title: "Groceries", rgb: [0.2, 0.78, 0.35], reminders: [
                Reminder(title: "Milk", lastModifiedDate: day(-4)),
                Reminder(title: "Olive oil", priority: 9, lastModifiedDate: day(-4)),
                Reminder(title: "Bread", completionDate: day(-1), lastModifiedDate: day(-1))
            ]),
            List(title: "Someday", rgb: [0.69, 0.32, 0.87], reminders: [])
        ])
    }

    private static func day(_ offset: Int, hour: Int = 0) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())) ?? Date()
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }
}
#endif
