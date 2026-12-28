import SwiftUI

struct MainTabPicker: View {
    @EnvironmentObject private var remindersData: RemindersData
    @ObservedObject private var userPreferences = UserPreferences.shared

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                let isSelected = userPreferences.selectedMainTab == tab
                Button {
                    select(tab)
                } label: {
                    Text(tab.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isSelected ? .primary : .secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.primary.opacity(isSelected ? 0.16 : 0))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(KeyEquivalent(tab.shortcutKey), modifiers: .command)
                .help(String("⌘\(tab.shortcutKey)"))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .fixedSize()
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.07)))
    }

    private func select(_ tab: MainTab) {
        remindersData.showingSearch = false
        remindersData.showingRecentReminders = false
        userPreferences.selectedMainTab = tab
    }
}

#Preview {
    MainTabPicker()
        .previewEnvironment()
}
