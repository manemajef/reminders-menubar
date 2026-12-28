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

/// Moves a reminder dropped on the view to `day`. Without a day, the view accepts no drops.
struct ReminderDropTargetModifier: ViewModifier {
    @EnvironmentObject private var remindersData: RemindersData

    let day: Date?
    let rowId: String
    /// The rows of the same day that a reminder is being dragged over.
    @Binding var targetedRows: Set<String>

    func body(content: Content) -> some View {
        if let day {
            content.onDrop(of: [.rmbReminderId], isTargeted: isTargeted) { providers in
                handleDrop(providers, on: day)
            }
        } else {
            content
        }
    }

    private var isTargeted: Binding<Bool> {
        Binding(
            get: { targetedRows.contains(rowId) },
            set: { isTargeted in
                if isTargeted {
                    targetedRows.insert(rowId)
                } else {
                    targetedRows.remove(rowId)
                }
            }
        )
    }

    private func handleDrop(_ providers: [NSItemProvider], on day: Date) -> Bool {
        guard let provider = providers.first else { return false }

        _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.rmbReminderId.identifier) { data, _ in
            guard let data else { return }
            let reminderId = String(bytes: data, encoding: .utf8) ?? ""
            Task { @MainActor in
                remindersData.moveReminder(withId: reminderId, to: day)
            }
        }
        return true
    }
}
