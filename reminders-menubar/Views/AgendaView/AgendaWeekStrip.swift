import SwiftUI

struct AgendaWeekStrip: View {
    @ObservedObject private var userPreferences = UserPreferences.shared
    @ObservedObject var model: AgendaModel
    let reminders: [ReminderItem]

    private static let maximumDotCount = 4

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 2) {
                Text(model.startDay.monthDescription)
                    .font(.headline)

                Spacer()

                arrowButton(.chevronLeft, help: rmbLocalized(.agendaPreviousWeekHelp), key: "[", weeks: -1)

                Button {
                    model.showToday()
                } label: {
                    Text(rmbLocalized(.upcomingRemindersTodayFilterOption))
                        .font(.callout)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                }
                .keyboardShortcut("t", modifiers: .command)
                .modifier(ToolbarButtonModifier())
                .help(String("⌘T"))

                arrowButton(.chevronRight, help: rmbLocalized(.agendaNextWeekHelp), key: "]", weeks: 1)
            }

            HStack(spacing: 0) {
                ForEach(model.weekDays, id: \.self) { day in
                    dayButton(day)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }

    private func arrowButton(_ symbol: RmbSymbol, help: String, key: KeyEquivalent, weeks: Int) -> some View {
        Button {
            model.moveByWeeks(weeks)
        } label: {
            Image(rmbSymbol: symbol)
                .frame(width: 22, height: 22)
        }
        .keyboardShortcut(key, modifiers: .command)
        .modifier(ToolbarButtonModifier())
        .help("\(help) (⌘\(String(key.character)))")
        .accessibilityLabel(help)
    }

    private func dayButton(_ day: Date) -> some View {
        let isSelected = day == model.startDay
        return Button {
            model.show(day)
        } label: {
            VStack(spacing: 2) {
                Text(day.formatted(template: "EEEEE"))
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(day.formatted(template: "d"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isSelected ? .white : (day.isToday ? .accentColor : .primary))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.accentColor.opacity(isSelected ? 1 : 0)))
                dots(for: day)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.absoluteDateDescription(withTime: false))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Filled marks are events and rings are reminders, as in the list below.
    private func dots(for day: Date) -> some View {
        let eventEntries = AgendaDay(day: day, events: model.events, reminders: []).entries
        let eventColors = eventEntries.compactMap { entry -> Color? in
            guard case .event(let event) = entry.content else {
                return nil
            }
            return event.color
        }
        let reminderColors = reminders
            .filter { $0.reminder.dueDateComponents?.date?.isSameDay(as: day) ?? false }
            .compactMap { $0.reminder.calendar.map { Color($0.color) } }
        // Leaves room for at least one reminder on days with many events.
        let visibleEventCount = Self.maximumDotCount - min(reminderColors.count, 1)
        let visibleEventColors = Array(eventColors.prefix(visibleEventCount))
        let visibleReminderColors = Array(reminderColors.prefix(Self.maximumDotCount - visibleEventColors.count))

        return HStack(spacing: 2) {
            ForEach(visibleEventColors.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1).fill(visibleEventColors[index])
                    .frame(width: 5, height: 5)
            }
            ForEach(visibleReminderColors.indices, id: \.self) { index in
                Circle().strokeBorder(visibleReminderColors[index], lineWidth: 1.2)
                    .frame(width: 5, height: 5)
            }
        }
        .frame(height: 5)
    }
}
