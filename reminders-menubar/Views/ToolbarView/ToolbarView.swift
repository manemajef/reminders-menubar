import SwiftUI

struct ToolbarView: View {
    @EnvironmentObject var remindersData: RemindersData
    @ObservedObject private var userPreferences = UserPreferences.shared

    var body: some View {
        HStack(spacing: 4) {
            CreateReminderButton()
                .disabled(remindersData.availableCalendars.isEmpty)

            MainTabPicker()

            Spacer()
            
            SearchRemindersButton()
                .disabled(remindersData.availableCalendars.isEmpty)

            // NOTE: Recent reminders and the list filter belong to the lists, so the agenda leaves them out.
            if userPreferences.selectedMainTab == .lists {
                RecentRemindersButton()
                    .disabled(remindersData.availableCalendars.isEmpty)

                FilterReminderListButton()
                    .disabled(remindersData.availableCalendars.isEmpty)
            }

            UpdateAvailableButton()

            OpenSettingButton()
        }
        .padding(.top, 10)
        .padding(.trailing, 10)
        .padding(.leading, 14)
        .padding(.bottom, 6)
    }
}

#Preview {
    ToolbarView()
        .previewEnvironment()
}
