import EventKit
import SwiftUI

/// Reads events from the user's calendars. It never changes them.
@MainActor
final class CalendarEventsService {
    enum Access {
        case notDetermined
        case denied
        case granted
    }

    static let shared = CalendarEventsService()

    private var eventStore = EKEventStore()

    private init() {
        // This prevents others from using the default '()' initializer for this class.
    }

    var access: Access {
        #if DEBUG
        if MockReminders.isEnabled {
            return .granted
        }
        #endif
        let status = EKEventStore.authorizationStatus(for: .event)
        if status == .notDetermined {
            return .notDetermined
        }
        if #available(macOS 14.0, *) {
            return status == .fullAccess ? .granted : .denied
        }
        return status == .authorized ? .granted : .denied
    }

    func requestAccess() async {
        do {
            if #available(macOS 14.0, *) {
                _ = try await eventStore.requestFullAccessToEvents()
            } else {
                _ = try await eventStore.requestAccess(to: .event)
            }
        } catch {
            print("Error requesting access to calendar events:", error.localizedDescription)
        }
        // A store created before access was granted may keep returning no events.
        eventStore = EKEventStore()
    }

    func events(from startDate: Date, to endDate: Date) -> [AgendaEvent] {
        #if DEBUG
        if MockReminders.isEnabled {
            return MockAgendaEvents.sample.filter { $0.startDate < endDate && $0.endDate > startDate }
        }
        #endif
        guard access == .granted else { return [] }

        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: nil)
        return eventStore.events(matching: predicate)
            .filter { $0.status != .canceled && !isDeclined($0) }
            .map { event in
                AgendaEvent(
                    // Occurrences of a recurring event share the identifier.
                    id: "\(event.calendarItemIdentifier)-\(event.startDate.timeIntervalSince1970)",
                    title: event.title ?? "",
                    location: event.location,
                    startDate: event.startDate,
                    endDate: event.endDate,
                    isAllDay: event.isAllDay,
                    color: Color(event.calendar.color)
                )
            }
    }

    private func isDeclined(_ event: EKEvent) -> Bool {
        event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
    }
}
