import SwiftUI

struct AgendaView: View {
    @EnvironmentObject private var remindersData: RemindersData
    @ObservedObject private var userPreferences = UserPreferences.shared
    @ObservedObject var model: AgendaModel

    private let minuteTimer = Timer.publish(every: 30, tolerance: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        let days = agendaDays

        VStack(spacing: 0) {
            AgendaQuickAddField(model: model)
            AgendaWeekStrip(model: model, reminders: remindersData.upcomingReminders)

            Divider()
                .padding(.horizontal, 14)

            List {
                calendarAccessRow

                if model.isShowingToday, !overdueReminders.isEmpty {
                    AgendaDaySection(day: nil, entries: overdueReminders.map { item in
                        AgendaEntry(id: "overdue-\(item.id)", content: .reminder(item))
                    })
                }

                ForEach(days) { day in
                    AgendaDaySection(day: day.day, entries: day.entries)
                }

                ShowMoreRemindersButton {
                    model.showMoreDays()
                }
            }
            .modifier(ReminderListModifier(animationValue: days))
            // Starts at the top again when another day is picked.
            .id(model.startDay)
        }
        .onAppear { model.refreshEvents() }
        .onReceive(minuteTimer) { date in
            if AppDelegate.shared.popover.isShown {
                model.now = date
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSPopover.willShowNotification)) { _ in
            model.now = Date()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .EKEventStoreChanged)
                .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
        ) { _ in
            model.refreshEvents()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)
        ) { _ in
            model.showToday()
        }
        .onChange(of: userPreferences.showCalendarEventsInAgenda) { _ in
            model.refreshEvents()
        }
    }

    // MARK: - Content

    private var overdueReminders: [ReminderItem] {
        let today = Calendar.current.startOfDay(for: model.now)
        return remindersData.upcomingReminders.filter { item in
            item.reminder.dueDateComponents?.date.map { $0 < today } ?? false
        }
    }

    private var agendaDays: [AgendaDay] {
        let calendar = Calendar.current
        let remindersByDay = Dictionary(grouping: remindersData.upcomingReminders) { item in
            calendar.startOfDay(for: item.reminder.dueDateComponents?.date ?? .distantPast)
        }
        return model.visibleDays.map { day in
            AgendaDay(
                day: day,
                events: model.events,
                reminders: remindersByDay[day, default: []],
                draft: draftEntry(on: day),
                now: model.now.isSameDay(as: day) ? model.now : nil
            )
        }
    }

    private func draftEntry(on day: Date) -> AgendaEntry? {
        let draft = model.draft
        let title = model.draftTitle
        guard draft.hasDueDate, draft.date.isSameDay(as: day), !title.isEmpty else { return nil }
        return AgendaEntry(id: "draft", content: .draft(title: title), startDate: draft.hasTime ? draft.date : nil)
    }

    @ViewBuilder private var calendarAccessRow: some View {
        if userPreferences.showCalendarEventsInAgenda, model.calendarAccess != .granted {
            Button {
                model.connectCalendar()
            } label: {
                Label(
                    model.calendarAccess == .notDetermined
                        ? rmbLocalized(.agendaConnectCalendarButton)
                        : rmbLocalized(.agendaCalendarAccessDeniedButton),
                    rmbSymbol: .calendar
                )
                .font(.callout)
            }
            .buttonStyle(.borderless)
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
        }
    }
}

#Preview {
    AgendaView(model: AgendaModel())
        .frame(width: 360, height: 640)
        .previewEnvironment()
}
