import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let rmbReminderId = UTType(exportedAs: "br.com.damascenorafael.reminders-menubar.reminder-id")
}

extension NSItemProvider {
    convenience init(reminderId: String) {
        self.init()
        registerDataRepresentation(
            forTypeIdentifier: UTType.rmbReminderId.identifier,
            visibility: .all
        ) { completion in
            completion(Data(reminderId.utf8), nil)
            return nil
        }
    }
}

struct ReminderDropTargetModifier: ViewModifier {
    @EnvironmentObject private var remindersData: RemindersData

    let groupKind: UpcomingReminderGroup.Kind
    @Binding var isTargeted: Bool

    func body(content: Content) -> some View {
        if groupKind == .overdue {
            content
        } else {
            content.onDrop(of: [.rmbReminderId], isTargeted: $isTargeted) { providers in
                handleDrop(providers)
            }
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.rmbReminderId.identifier) { data, _ in
            guard let data else { return }
            let reminderId = String(bytes: data, encoding: .utf8) ?? ""
            Task { @MainActor in
                remindersData.moveUpcomingReminder(withId: reminderId, to: groupKind)
            }
        }
        return true
    }
}
