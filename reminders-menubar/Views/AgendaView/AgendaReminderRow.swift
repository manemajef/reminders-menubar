import SwiftUI

struct AgendaReminderRow: View {
    @EnvironmentObject private var copyCoordinator: CopyShortcutCoordinator
    @Environment(\.appHasPopoverOpen) private var appHasPopoverOpen

    let reminderItem: ReminderItem
    let time: Date?
    let showsDueDate: Bool

    @State private var isHovered = false
    @State private var isPendingCompletion = false
    @State private var showingEditPopover = false
    @State private var showingRemoveAlert = false

    private var isMenuVisible: Bool {
        isHovered || showingEditPopover
    }

    var body: some View {
        // The list may be missing while the reminder is being deleted.
        if reminderItem.reminder.calendar != nil {
            row
        }
    }

    private var row: some View {
        HStack(spacing: AgendaRowLayout.spacing) {
            AgendaTimeLabel(text: time?.timeDescription)
                .foregroundColor(reminderItem.reminder.isExpired ? .rmbColor(.expiredDate) : .secondary)

            ReminderCompleteButton(reminderItem: reminderItem, isPendingCompletion: $isPendingCompletion)

            // A button instead of a tap gesture, which would prevent the row from being dragged.
            Button {
                showingEditPopover = true
            } label: {
                HStack(spacing: 4) {
                    titleText
                        .lineLimit(2)
                    Spacer(minLength: showsDueDate ? 4 : AgendaRowLayout.menuWidth)
                    if showsDueDate {
                        dueDateText
                            .opacity(isMenuVisible ? 0 : 1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isPendingCompletion || appHasPopoverOpen.wrappedValue)
        }
        .overlay(optionsMenu, alignment: .trailing)
        .opacity(isPendingCompletion ? 0.6 : 1)
        .onDrag { NSItemProvider(reminderId: reminderItem.id) }
        .onHover { isHovered in
            self.isHovered = isHovered
            if isHovered {
                copyCoordinator.setHovered(reminderId: reminderItem.id) { copyReminder() }
            } else {
                copyCoordinator.clearIfCurrent(reminderId: reminderItem.id)
            }
        }
        .onDisappear {
            copyCoordinator.clearIfCurrent(reminderId: reminderItem.id)
        }
        .onChange(of: showingEditPopover) { isOpen in
            appHasPopoverOpen.wrappedValue = isOpen
        }
        .alert(isPresented: $showingRemoveAlert) {
            removeReminderAlert(for: reminderItem.reminder)
        }
    }

    private var titleText: Text {
        let reminder = reminderItem.reminder
        var text = Text(reminder.title ?? "")
        if let prioritySymbol = reminder.ekPriority.rmbSymbol {
            let symbolText = Text(Image(rmbSymbol: prioritySymbol)).foregroundColor(Color(reminder.calendar.color))
            text = symbolText + Text(verbatim: " ") + text
        }
        if reminder.isFlagged {
            text = Text(Image(rmbSymbol: .flagFill)).foregroundColor(.orange) + Text(verbatim: " ") + text
        }
        return text
    }

    @ViewBuilder private var dueDateText: some View {
        if let dueDate = reminderItem.reminder.dueDateComponents?.date {
            Text(dueDate.formatted(template: "dMMM"))
                .font(.footnote)
                .foregroundColor(.rmbColor(.expiredDate))
                .fixedSize()
        }
    }

    private var optionsMenu: some View {
        ReminderEllipsisMenuView(
            showingEditPopover: $showingEditPopover,
            showingRemoveAlert: $showingRemoveAlert,
            onCopyReminder: { copyReminder() },
            reminder: reminderItem.reminder,
            reminderHasChildren: reminderItem.hasChildren
        )
        .opacity(isMenuVisible ? 1 : 0)
        .popover(isPresented: $showingEditPopover, arrowEdge: .trailing) {
            ReminderEditView(
                isPresented: $showingEditPopover,
                reminder: reminderItem.reminder,
                reminderHasChildren: reminderItem.hasChildren
            )
        }
    }

    private func copyReminder() {
        ReminderCopyService.copyReminder(reminderItem.reminder)
    }
}
