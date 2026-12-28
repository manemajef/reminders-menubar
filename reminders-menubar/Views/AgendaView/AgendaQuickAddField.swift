import SwiftUI

struct AgendaQuickAddField: View {
    @EnvironmentObject private var remindersData: RemindersData
    @EnvironmentObject private var typingCoordinator: NewReminderTypingCoordinator
    @ObservedObject private var userPreferences = UserPreferences.shared
    @ObservedObject var model: AgendaModel

    @State private var showingFullEditor = false
    @State private var textHeight = NSLayoutManager().defaultLineHeight(
        for: .systemFont(ofSize: NSFont.systemFontSize)
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(rmbSymbol: .plus)
                    .foregroundColor(.secondary)

                textField

                fullEditorButton
            }
            .padding(.leading, 8)
            .padding(.trailing, 4)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.rmbColor(.textFieldBackground(isTransparent: userPreferences.isTransparencyEnabled)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(model.hasDraftText ? Color.accentColor : Color.rmbColor(.borderContrast))
            )

            if model.hasDraftText {
                draftSummary
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 2)
        .padding(.bottom, 8)
        .onAppear {
            // The list for new reminders may have changed since the agenda was last visible.
            if !model.hasDraftText {
                model.resetDraft(savingTo: remindersData.calendarForSaving, keepsFocus: false)
            }
            focusIfTyping()
        }
        .onChange(of: typingCoordinator.isHandoffActive) { _ in
            focusIfTyping()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSPopover.didCloseNotification,
                object: AppDelegate.shared.popover
            )
        ) { _ in
            showingFullEditor = false
            typingCoordinator.reset()
        }
    }

    private var textField: some View {
        RmbHighlightedTextField(
            placeholder: rmbLocalized(.agendaQuickAddPlaceholder),
            text: $model.draft.title,
            highlightedTexts: model.draft.highlightedTexts,
            textContainerDynamicHeight: $textHeight,
            focusTrigger: $model.focusTrigger
        )
        .onDidBecomeFirstResponder { textView in
            typingCoordinator.replayPendingEvents(in: textView)
        }
        .onSubmit { save() }
        .autoComplete(
            isInitialCharValid: { char in
                CalendarParser.isInitialCharValid(char) || TagParser.isInitialCharValid(char)
            },
            suggestions: { initialChar, typingWord in
                if TagParser.isInitialCharValid(initialChar) {
                    return TagParser.autoCompleteSuggestions(typingWord)
                }
                return CalendarParser.autoCompleteSuggestions(typingWord)
            }
        )
        .frame(height: textHeight)
        .id(model.draftFieldId)
    }

    private var fullEditorButton: some View {
        Button {
            showingFullEditor = true
        } label: {
            Text(String("⌘N"))
                .font(.footnote)
                .foregroundColor(.secondary)
                .padding(4)
        }
        .keyboardShortcut("n", modifiers: .command)
        .modifier(ToolbarButtonModifier())
        .help(rmbLocalized(.newReminderButtonHelp))
        .sheet(isPresented: $showingFullEditor) {
            model.resetDraft(savingTo: remindersData.calendarForSaving, keepsFocus: false)
        } content: {
            ReminderEditView(isPresented: $showingFullEditor, draft: model.draft)
        }
    }

    private var draftSummary: some View {
        HStack {
            Text(summaryText)
                .lineLimit(1)

            Spacer()

            Button {
                save()
            } label: {
                Text("⏎ \(rmbLocalized(.agendaQuickAddButton))")
            }
            .buttonStyle(.borderless)
            .disabled(model.draftTitle.isEmpty)
        }
        .font(.footnote)
        .foregroundColor(.secondary)
        .padding(.horizontal, 2)
    }

    private var summaryText: String {
        let draft = model.draft
        let date = draft.hasDueDate
            ? draft.date.relativeDateDescription(withTime: draft.hasTime)
            : rmbLocalized(.upcomingRemindersNoDateGroupTitle)
        return [date, draft.calendar?.title].compactMap { $0 }.joined(separator: " · ")
    }

    private func focusIfTyping() {
        if typingCoordinator.isHandoffActive {
            model.focusTrigger = UUID()
        }
    }

    private func save() {
        guard let list = model.saveDraft() else { return }
        remindersData.calendarForSaving = list
        if userPreferences.closePopoverAfterCreatingReminder {
            AppDelegate.shared.popover.performClose(nil)
        }
    }
}
