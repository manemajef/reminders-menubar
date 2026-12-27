#if DEBUG
import AppKit
import EventKit

/// Mock data for previews, and for the dev app when launched with `-useMockReminders YES`.
///
/// Uses a private copy of real reminders when one was exported, and the made-up `sample` otherwise.
/// Launch the dev app with `-exportMockReminders YES` to create that copy. It is saved in the app's
/// sandbox container, outside the repository, so it can't be committed by accident.
///
/// Changes made to mock reminders stay in memory and are gone on the next launch.
enum MockReminders {
    static let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    static let isEnabled = isPreview || UserDefaults.standard.bool(forKey: "useMockReminders")

    /// Preferences used with mock data. Every launch starts from the app's default settings.
    static let defaults: UserDefaults = {
        let suiteName = "mock-reminders"
        guard let defaults = UserDefaults(suiteName: suiteName) else { return .standard }
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }()

    static func makeEventStore() -> EKEventStore {
        isEnabled ? MockEventStore(load()) : EKEventStore()
    }

    /// A word that is sure to have search results, whichever data is in use.
    static var searchText: String {
        let titles = load().lists.flatMap(\.reminders).filter { $0.completionDate == nil }.map(\.title)
        let words = titles.flatMap { $0.split(separator: " ") }
        return words.first { $0.count > 2 }.map(String.init) ?? ""
    }

    private static func load() -> Snapshot {
        guard let data = try? Data(contentsOf: privateCopyUrl()),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            return sample
        }
        return snapshot
    }

    private static func privateCopyUrl() throws -> URL {
        try FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("MockReminders.json")
    }
}

// MARK: - Data

extension MockReminders {
    struct Snapshot: Codable {
        var createdAt: Date
        var lists: [List]
    }

    struct List: Codable {
        var title: String
        var rgb: [Double]
        var reminders: [Reminder]
    }

    struct Reminder: Codable {
        var title: String
        var notes: String?
        var url: URL?
        var dueDate: Date?
        var hasTime = false
        var priority = 0
        var frequency: Int?
        var tags: [String] = []
        var isFlagged = false
        var isUrgent = false
        var completionDate: Date?
        var lastModifiedDate = Date()
        var children: [Reminder] = []
    }
}

// MARK: - Export

extension MockReminders {
    /// Copies the real reminders to the private file and quits. Only reads from Apple Reminders.
    @MainActor
    static func exportIfRequested() -> Bool {
        guard UserDefaults.standard.bool(forKey: "exportMockReminders"), !isEnabled else { return false }

        RemindersService.shared.requestAccess { granted, _ in
            Task { @MainActor in
                guard granted else {
                    NSLog("MockReminders: no access to reminders")
                    exit(1)
                }
                do {
                    let snapshot = await makeSnapshot()
                    try JSONEncoder().encode(snapshot).write(to: privateCopyUrl(), options: .atomic)
                    NSLog("MockReminders: exported \(snapshot.lists.count) lists")
                    exit(0)
                } catch {
                    NSLog("MockReminders: export failed, \(error.localizedDescription)")
                    exit(1)
                }
            }
        }
        return true
    }

    @MainActor
    private static func makeSnapshot() async -> Snapshot {
        // Old completed reminders never show up in the app, so they are left out.
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? .distantPast
        let reminders = await RemindersService.shared.fetchAllReminders().filter {
            !$0.isCompleted || ($0.lastModifiedDate ?? .distantPast) >= cutoffDate
        }
        let ids = Set(reminders.map(\.calendarItemIdentifier))
        let childrenByParentId = Dictionary(grouping: reminders, by: { $0.parentId })

        let lists = RemindersService.shared.getCalendars().map { calendar in
            let color = calendar.color.usingColorSpace(.sRGB) ?? .systemBlue
            let topLevel = reminders.filter { reminder in
                reminder.calendar?.calendarIdentifier == calendar.calendarIdentifier
                    && !(reminder.parentId.map(ids.contains) ?? false)
            }
            return List(
                title: calendar.title,
                rgb: [color.redComponent, color.greenComponent, color.blueComponent].map { Double($0) },
                reminders: topLevel.map { parent in
                    var copy = makeCopy(of: parent)
                    copy.children = childrenByParentId[parent.calendarItemIdentifier, default: []].map(makeCopy)
                    return copy
                }
            )
        }
        return Snapshot(createdAt: Date(), lists: lists)
    }

    private static func makeCopy(of reminder: EKReminder) -> Reminder {
        var isUrgent = false
        if #available(macOS 26, *) {
            isUrgent = reminder.isUrgent
        }
        return Reminder(
            title: reminder.title ?? "",
            notes: reminder.notes,
            url: reminder.attachedUrl,
            dueDate: reminder.dueDateComponents?.date,
            hasTime: reminder.hasTime,
            priority: reminder.priority,
            frequency: reminder.recurrenceRules?.first?.frequency.rawValue,
            tags: reminder.ekTags.map(\.name),
            isFlagged: reminder.isFlagged,
            isUrgent: isUrgent,
            completionDate: reminder.completionDate,
            lastModifiedDate: reminder.lastModifiedDate ?? Date()
        )
    }
}
#endif
