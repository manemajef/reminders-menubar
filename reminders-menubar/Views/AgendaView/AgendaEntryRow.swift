import SwiftUI

@MainActor
enum AgendaRowLayout {
    static let spacing: CGFloat = 8
    static let markWidth: CGFloat = 14
    /// Room for the options menu that appears on hover.
    static let menuWidth: CGFloat = 22

    static var timeWidth: CGFloat {
        UserPreferences.shared.timeFormatIs24Hour ? 38 : 58
    }

    static var titleIndent: CGFloat {
        timeWidth + markWidth + 2 * spacing
    }
}

struct AgendaEntryRow: View {
    let entry: AgendaEntry
    let showsDueDate: Bool

    var body: some View {
        switch entry.content {
        case .event(let event):
            AgendaEventRow(event: event, startDate: entry.startDate, endDate: entry.endDate)
        case .reminder(let reminderItem):
            AgendaReminderRow(reminderItem: reminderItem, time: entry.startDate, showsDueDate: showsDueDate)
        case .draft(let title):
            AgendaDraftRow(title: title, time: entry.startDate)
        case .now:
            AgendaNowRow(time: entry.startDate ?? Date())
        }
    }
}

struct AgendaTimeLabel: View {
    let text: String?

    var body: some View {
        Text(text ?? "")
            .font(.system(size: 11).monospacedDigit())
            .lineLimit(1)
            .frame(width: AgendaRowLayout.timeWidth, alignment: .leading)
    }
}

// MARK: - Event

private struct AgendaEventRow: View {
    let event: AgendaEvent
    let startDate: Date?
    let endDate: Date?

    private var isPast: Bool {
        event.endDate.isPast
    }

    var body: some View {
        HStack(spacing: AgendaRowLayout.spacing) {
            VStack(alignment: .leading, spacing: 1) {
                AgendaTimeLabel(text: startDate?.timeDescription ?? rmbLocalized(.agendaAllDay))
                if let endDate {
                    AgendaTimeLabel(text: endDate.timeDescription)
                }
            }
            .foregroundColor(.secondary)

            RoundedRectangle(cornerRadius: 2)
                .fill(event.color)
                .frame(width: 4)
                .frame(width: AgendaRowLayout.markWidth)

            Text(event.title)
                .foregroundColor(isPast ? .secondary : .primary)
                .lineLimit(2)

            Spacer(minLength: 4)

            if let location = event.location, !location.isEmpty {
                Text(location)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: 100, alignment: .trailing)
                    .help(location)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Draft

private struct AgendaDraftRow: View {
    let title: String
    let time: Date?

    var body: some View {
        HStack(spacing: AgendaRowLayout.spacing) {
            AgendaTimeLabel(text: time?.timeDescription)
            Circle()
                .strokeBorder(Color.accentColor, lineWidth: 1.5)
                .frame(width: AgendaRowLayout.markWidth, height: AgendaRowLayout.markWidth)
            Text(title)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.accentColor.opacity(0.18))
                .padding(.horizontal, -4)
        )
    }
}

// MARK: - Current time

private struct AgendaNowRow: View {
    let time: Date

    var body: some View {
        HStack(spacing: AgendaRowLayout.spacing) {
            AgendaTimeLabel(text: time.timeDescription)
            Rectangle()
                .frame(height: 1)
        }
        .foregroundColor(.rmbColor(.expiredDate))
        .accessibilityElement(children: .combine)
    }
}
