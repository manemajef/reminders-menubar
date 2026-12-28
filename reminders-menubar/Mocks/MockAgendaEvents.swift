#if DEBUG
import SwiftUI

enum MockAgendaEvents {
    /// Made-up events. This file is public: don't paste real ones here.
    static var sample: [AgendaEvent] {
        [
            event("Team sync", day: 0, from: (9, 30), to: (10, 30), color: .yellow),
            event("פגישה עם נועה", day: 0, from: (16, 0), to: (16, 45), color: .yellow, location: "קפה הגינה"),
            event("שיעור ספרדית", day: 1, from: (10, 0), to: (11, 30), color: .purple, location: "Room 4"),
            event("Conference", day: 3, days: 2, color: .green),
            event("Dinner at Maya’s", day: 3, from: (21, 0), to: (23, 30), color: .purple),
            event("Night train", day: 5, from: (22, 0), to: (30, 15), color: .yellow)
        ]
    }

    private static func event(
        _ title: String,
        day: Int,
        from start: (hour: Int, minute: Int),
        to end: (hour: Int, minute: Int),
        color: Color,
        location: String? = nil
    ) -> AgendaEvent {
        AgendaEvent(
            id: "\(title)-\(day)",
            title: title,
            location: location,
            startDate: date(day: day, hour: start.hour, minute: start.minute),
            endDate: date(day: day, hour: end.hour, minute: end.minute),
            isAllDay: false,
            color: color
        )
    }

    private static func event(_ title: String, day: Int, days: Int, color: Color) -> AgendaEvent {
        AgendaEvent(
            id: "\(title)-\(day)",
            title: title,
            location: nil,
            startDate: date(day: day),
            endDate: date(day: day + days).addingTimeInterval(-1),
            isAllDay: true,
            color: color
        )
    }

    private static func date(day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        let calendar = Calendar.current
        let components = DateComponents(day: day, hour: hour, minute: minute)
        return calendar.date(byAdding: components, to: calendar.startOfDay(for: Date())) ?? Date()
    }
}
#endif
