import AppKit
import EventKit

@MainActor
final class AgendaModel: ObservableObject {
    private static let dayBatchSize = 14

    /// The first day in the list.
    @Published private(set) var startDay = Calendar.current.startOfDay(for: Date())
    @Published private var dayCount = dayBatchSize
    @Published private(set) var events: [AgendaEvent] = []
    @Published private(set) var calendarAccess = CalendarEventsService.shared.access
    @Published var now = Date()

    @Published var draft = RmbReminder()
    @Published var focusTrigger: UUID?
    /// Changes to replace the text field, because it ignores outside changes to its text while it has focus.
    @Published private(set) var draftFieldId = UUID()

    private let calendar = Calendar.current

    // MARK: - Days

    private var today: Date {
        calendar.startOfDay(for: Date())
    }

    var isShowingToday: Bool {
        startDay == today
    }

    var visibleDays: [Date] {
        (0..<dayCount).compactMap { calendar.date(byAdding: .day, value: $0, to: startDay) }
    }

    /// The seven days of the week that contains the first visible day.
    var weekDays: [Date] {
        let firstWeekday = UserPreferences.shared.firstWeekday ?? calendar.firstWeekday
        let offset = (calendar.component(.weekday, from: startDay) - firstWeekday + 7) % 7
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 - offset, to: startDay) }
    }

    func show(_ day: Date) {
        startDay = calendar.startOfDay(for: day)
        dayCount = Self.dayBatchSize
        refreshEvents()
    }

    func showToday() {
        now = Date()
        show(now)
    }

    func moveByWeeks(_ weeks: Int) {
        guard let day = calendar.date(byAdding: .day, value: 7 * weeks, to: startDay) else { return }
        show(day)
    }

    func showMoreDays() {
        dayCount += Self.dayBatchSize
        refreshEvents()
    }

    // MARK: - Events

    func refreshEvents() {
        calendarAccess = CalendarEventsService.shared.access
        guard UserPreferences.shared.showCalendarEventsInAgenda,
              let firstDay = (weekDays + visibleDays).min(),
              let lastDay = (weekDays + visibleDays).max(),
              let endDate = calendar.date(byAdding: .day, value: 1, to: lastDay) else {
            events = []
            return
        }
        events = CalendarEventsService.shared.events(from: firstDay, to: endDate)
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

    // MARK: - New reminder

    var hasDraftText: Bool {
        !draft.title.isEmpty
    }

    var draftTitle: String {
        draft.titleRemovingParsedTokens()
    }

    /// Clears the field for a new reminder. `keepsFocus` lets the user type the next one right away.
    func resetDraft(savingTo list: EKCalendar? = nil, keepsFocus: Bool = true) {
        var newDraft = RmbReminder()
        if let list = list ?? draft.calendar {
            newDraft.userDidSetCalendar(list)
        }
        if UserPreferences.shared.autoSuggestToday {
            newDraft.setIsAutoSuggestingTodayForCreation()
        }
        draft = newDraft
        if keepsFocus {
            // Takes the old field out of use right away. Keys typed before the new field is ready are
            // collected by `NewReminderTypingCoordinator` instead of being added to the old text.
            NSApp.currentEvent?.window?.makeFirstResponder(nil)
        }
        focusTrigger = keepsFocus ? UUID() : nil
        draftFieldId = UUID()
    }

    /// Saves the draft and returns the list it was added to, or nil if it can't be saved yet.
    func saveDraft() -> EKCalendar? {
        let title = draftTitle
        guard !title.isEmpty, let list = draft.calendar else { return nil }

        var reminder = draft
        reminder.prepareToSave()
        reminder.title = title
        RemindersService.shared.createNew(with: reminder, in: list)
        resetDraft(savingTo: list)
        return list
    }
}
