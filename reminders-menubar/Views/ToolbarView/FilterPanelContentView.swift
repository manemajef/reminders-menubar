import EventKit
import SwiftUI

struct FilterPanelContentView: View {
    @EnvironmentObject var remindersData: RemindersData
    @ObservedObject private var userPreferences = UserPreferences.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            upcomingRemindersRow

            MenuSeparator()

            calendarsSection

            if !remindersData.availableTags.isEmpty {
                MenuSeparator()
                tagsSection
            }
        }
        .modifier(PanelContainerStyle())
    }

    // MARK: - Upcoming Reminders

    private var upcomingRemindersRow: some View {
        MenuRow(
            text: Text(rmbLocalized(.upcomingRemindersButton)),
            isSelected: userPreferences.showUpcomingReminders
        ) {
            userPreferences.showUpcomingReminders.toggle()
        }
    }

    // MARK: - Calendars

    private var calendarsSection: some View {
        ForEach(remindersData.availableCalendars, id: \.calendarIdentifier) { calendar in
            let isSelected = remindersData.calendarIdentifiersFilter.contains(calendar.calendarIdentifier)
            MenuRow(
                text: ColoredDotTitle.text(calendar.title, color: Color(calendar.color)),
                isSelected: isSelected
            ) {
                toggleFilter(calendar)
            }
        }
    }

    // NOTE: Kept out of the view builder, where Xcode previews can fail to compile it.
    private func toggleFilter(_ calendar: EKCalendar) {
        if let index = remindersData.calendarIdentifiersFilter.firstIndex(of: calendar.calendarIdentifier) {
            remindersData.calendarIdentifiersFilter.remove(at: index)
        } else {
            remindersData.calendarIdentifiersFilter.append(calendar.calendarIdentifier)
        }
    }

    // MARK: - Tags

    private var tagsSection: some View {
        ForEach(remindersData.availableTags, id: \.self) { tag in
            let isSelected = remindersData.tagsFilter.contains(tag)
            MenuRow(
                text: ColoredDotTitle.text(tag.name, color: Color.rmbColor(.tagHighlight), prefix: "#"),
                isSelected: isSelected
            ) {
                toggleFilter(tag)
            }
        }
    }

    private func toggleFilter(_ tag: Tag) {
        if let index = remindersData.tagsFilter.firstIndex(of: tag) {
            remindersData.tagsFilter.remove(at: index)
        } else {
            remindersData.tagsFilter.append(tag)
        }
    }
}

// MARK: - Menu Row

private struct MenuRow: View {
    let text: Text
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PanelRow { _ in
                HStack(spacing: 0) {
                    Image(rmbSymbol: .checkmark)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 20, alignment: .center)
                        .opacity(isSelected ? 1 : 0)

                    text
                        .font(.system(size: 13))
                        .lineLimit(1)

                    Spacer()
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Panel Row

private struct PanelRow<Content: View>: View {
    @ViewBuilder var content: (_ isHovered: Bool) -> Content

    @State private var isHovered = false

    var body: some View {
        content(isHovered)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .background(
                isHovered
                    ? RoundedRectangle(cornerRadius: 8).fill(Color.accentColor)
                    : nil
            )
            .foregroundColor(isHovered ? .white : .primary)
            .padding(.horizontal, 5)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// MARK: - Panel Container Style

private struct PanelContainerStyle: ViewModifier {
    @ObservedObject private var userPreferences = UserPreferences.shared

    func body(content: Content) -> some View {
        content
            .padding(.vertical, 5)
            .frame(minWidth: 120, maxWidth: 300)
            .fixedSize()
            .background(Color.rmbColor(.backgroundTheme(isTransparent: userPreferences.isTransparencyEnabled)))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.15), lineWidth: 0.5)
            )
    }
}

// MARK: - Menu Separator

private struct MenuSeparator: View {
    var body: some View {
        Divider()
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
    }
}

#Preview {
    FilterPanelContentView()
        .previewEnvironment()
}
