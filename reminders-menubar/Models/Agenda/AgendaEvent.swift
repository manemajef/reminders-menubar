import SwiftUI

struct AgendaEvent: Identifiable, Equatable {
    let id: String
    let title: String
    let location: String?
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let color: Color
}
