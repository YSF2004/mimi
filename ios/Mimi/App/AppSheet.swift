/// The sheets that can sit over the whole app. Only one is ever up, so they're one optional value
/// instead of a switch each.
enum AppSheet: String, Identifiable {
    /// Today's grocery list.
    case list
    /// Goal and foods to skip.
    case preferences
    /// Everything set once and left alone (opened from the pick's gear).
    case settings

    var id: String { rawValue }
}
