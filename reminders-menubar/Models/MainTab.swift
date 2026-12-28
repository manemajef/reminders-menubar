enum MainTab: String, CaseIterable {
    case lists
    case agenda

    var title: String {
        switch self {
        case .lists:
            return rmbLocalized(.mainTabLists)
        case .agenda:
            return rmbLocalized(.mainTabAgenda)
        }
    }

    var shortcutKey: Character {
        switch self {
        case .lists:
            return "1"
        case .agenda:
            return "2"
        }
    }
}
