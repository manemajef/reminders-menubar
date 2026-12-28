import AppKit

@MainActor
final class AgendaModel: ObservableObject {
    private static let dayBatchSize = 30

    @Published private var today = Calendar.current.startOfDay(for: Date())
    @Published private var dayCount = dayBatchSize
    @Published private(set) var events: [AgendaEvent] = []
    @Published private(set) var calendarAccess = CalendarEventsService.shared.access
    @Published var now = Date()

    private let calendar = Calendar.current

    // MARK: - Days

    var visibleDays: [Date] {
        (0..<dayCount).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    /// Goes back to the first days, starting today.
    func reset() {
        now = Date()
        today = calendar.startOfDay(for: now)
        dayCount = Self.dayBatchSize
        refreshEvents()
    }

    func showMoreDays() {
        dayCount += Self.dayBatchSize
        refreshEvents()
    }

    // MARK: - Events

    func refreshEvents() {
        calendarAccess = CalendarEventsService.shared.access
        guard UserPreferences.shared.showCalendarEventsInAgenda,
              let endDate = calendar.date(byAdding: .day, value: dayCount, to: today) else {
            events = []
            return
        }
        events = CalendarEventsService.shared.events(from: today, to: endDate)
    }

    func connectCalendar() {
        guard calendarAccess == .notDetermined else {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                NSWorkspace.shared.open(url)
            }
            return
        }
        Task {
            await CalendarEventsService.shared.requestAccess()
            refreshEvents()
        }
    }
}
