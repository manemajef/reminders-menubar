import SwiftUI

@MainActor
enum PreviewScreen: CaseIterable {
    case main
    case recent
    case search

    private static var loadedData: [PreviewScreen: RemindersData] = [:]

    /// Loads the data ahead of time, so it is already there in the first frame of a preview.
    static func loadAll() {
        allCases.forEach { _ = $0.remindersData }
    }

    fileprivate var remindersData: RemindersData {
        if let data = Self.loadedData[self] {
            return data
        }
        let data = RemindersData()
        switch self {
        case .main:
            break
        case .recent:
            data.showingRecentReminders = true
        case .search:
            data.showingSearch = true
            #if DEBUG
            data.searchText = MockReminders.searchText
            #endif
        }
        Self.loadedData[self] = data
        return data
    }
}

extension View {
    /// Gives a preview the mock reminders and everything else the app's views read from the environment.
    @MainActor
    func previewEnvironment(_ screen: PreviewScreen = .main) -> some View {
        self
            .environmentObject(screen.remindersData)
            .environmentObject(CopyShortcutCoordinator())
            .environmentObject(NewReminderTypingCoordinator())
    }
}
